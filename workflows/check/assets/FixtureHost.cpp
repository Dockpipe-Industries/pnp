#include <pipelang/json/HostedJsonAdapters.hpp>
#include <pipelang/model/native_host.hpp>

#include <array>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <memory>
#include <span>

namespace native = pipelang::native_app_v19;
namespace hostedJson = pipelang::json::hosted;
namespace model = pipelang::model;

extern "C" const native::HostedModel pnp_fixture;

/// @brief Verifies a NET-201 fixture of at most 64 KiB with the hosted PipeLang verifier.
/// @param argc Must be two, including the program name.
/// @param argv The first argument after the program name is the fixture path.
/// @return Zero on success or one on usage, read, binding, verification, or deadline failure.
/// @details The two-second budget starts before the file read. The host requests cancellation
/// if the deadline has passed when polling ends.
int main(int argc, char** argv)
{
    if (argc != 2) {
        std::cerr << "Expected the NET-201 fixture path\n";
        return 1;
    }

    constexpr std::size_t maximumBytes = 65536;
    const auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(2);
    std::array<std::uint8_t, maximumBytes + 1> bytes{};
    std::ifstream fixture(argv[1], std::ios::binary);
    fixture.read(reinterpret_cast<char*>(bytes.data()), bytes.size());
    if (!fixture.eof() || fixture.bad()) {
        std::cerr << "Could not read the NET-201 fixture within " << maximumBytes << " bytes\n";
        return 1;
    }

    const auto reader = std::make_shared<hostedJson::HostedJsonReader>();
    const auto output = std::make_shared<hostedJson::HostedDocumentValueOutput>(reader, maximumBytes);
    const std::array<native::HostedConstructorArgument, 2> services{reader, output};
    const auto verifier = native::HostedInstance::bind(pnp_fixture, services);
    if (!verifier.is_success()) {
        std::cerr << verifier.error() << '\n';
        return 1;
    }

    model::TaskScope scope;
    model::CancellationSource cancellation;
    const auto input = std::span(bytes).first(static_cast<std::size_t>(fixture.gcount()));
    const std::array<native::HostedCallArgument, 2> arguments{
        native::HostedValue::fromBytes(input), cancellation.token()
    };
    const auto task = verifier.value().startWithValues(scope, arguments);
    while (!task.completed() && std::chrono::steady_clock::now() < deadline)
        scope.poll();

    if (std::chrono::steady_clock::now() >= deadline) {
        cancellation.cancel();
        std::cerr << "NET-201 fixture verification exceeded its time budget\n";
        return 1;
    }

    const auto result = task.result();
    if (!result.is_success()) {
        std::cerr << result.error() << '\n';
        return 1;
    }
    return 0;
}

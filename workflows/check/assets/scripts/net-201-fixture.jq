def nonempty_string:
    type == "string" and length > 0;

def frame:
    type == "object"
    and (.kind | type == "number" and floor == . and . >= 0 and . <= 255)
    and (.payload | type == "string");

def vector:
    (.name | nonempty_string)
    and (.state | nonempty_string)
    and (.peer | nonempty_string)
    and (.next | nonempty_string)
    and (.input | frame and ((has("header_hex") | not)
        or (.header_hex | type == "string" and test("^[0-9A-Fa-f]{16}$"))))
    and (.output | frame)
    and (.output.payload | try (fromjson | type == "object") catch false);

length == 1
and (.[0] |
    .fixture_version == 1
    and (.profile | nonempty_string)
    and (.frame_encoding | nonempty_string)
    and (.setup | type == "object")
    and (.vectors |
        type == "array"
        and length > 0
        and all(.[]; vector)
        and (map(.name) | length == (unique | length))))

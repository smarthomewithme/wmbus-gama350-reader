# V4.9.1 — ESPHome Compatibility Fix

V4.9.1 is based on V4.9 commit `11b09de7f87ade632453f772c37940dbdb470c94`.
It uses the same upstream pin and the original eight patches, followed by
`0009-v4_9_1-esphome-compatibility.patch`.

ESPHome 2026.11.0 stopped re-exporting the allocating helpers from `helpers.h`.
`packet.cpp` now includes `esphome/core/alloc_helpers.h` when present.
Older cores can still provide `format_hex` through `helpers.h`. The existing
formatter and output are preserved.

The socket send, frame send and legacy MQTT registrations pass
`synchronous=False` where the API accepts the keyword. This is the same
default used by ESPHome when the keyword was omitted. Older registries keep
the original call signature. The newer MQTT apply registration is untouched.
The frame-to-socket code generator uses pointer member access for the existing
`Frame*` argument. Frame formats and the C++ send action are unchanged.
The JSON accessor is const-qualified for the 2026.10 MQTT apply wrapper.
It still serializes the same telegram with the same options.

Both component preparation paths verify the ninth patch. The GitHub bootstrap
invalidates caches from V4.9 and checks the prepared header and registrations
before marking the cache ready. Git patch bytes are kept as LF, including when
a Windows Git checkout was previously configured to use CRLF.

The compile-only workflow checks ESPHome 2026.11.0 with ESP-IDF 5.5.6 and
ESPHome 2026.10.0. The GitHub-source fixture instantiates the socket and MQTT
actions using test-only addresses. The repository's example YAML and all
CC1101 reception code are inherited from the V4.9 parent.

To use V4.9.1, pin the full commit SHA from the compatibility branch under
`external_components` and leave your radio, meter and automation settings
as they are. Validate and compile before any manual installation. The
workflow has no device upload step. To restore the preceding source, pin
`11b09de7f87ade632453f772c37940dbdb470c94` and use the previously working
ESPHome version.

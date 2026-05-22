# AzmaTest / AzmaIDL

AzmaTest is the test-and-tooling side of the AzmaIDL repository.
It gives you a parser, a CLI smoke driver, unit/fuzz helpers, docs tooling, and an agent skill for generating tests safely.

## What’s here

- `AzmaIDL.c` / `AzmaIDL.h`: parser and public API
- `Main.c`: small CLI for parsing a file and printing diagnostics
- `AzmaUnit.h`: header-only unit test helpers
- `AzmaFuzz.h`: header-only fuzz helpers
- `tests/`: smoke scripts
- `docs/`: rendered documentation pipeline
- `toolchain/`: helper scripts
- `extra/azmatest-skill/`: agent skill bundle

## Quick start

```sh
cmake -S . -B build
cmake --build build
```

If docs are enabled, HTML is generated in `build/docs/html/`.

## Smoke tests

Run the repository smoke checks directly:

```sh
sh tests/bootstrap.sh
sh tests/smoke_core_compile.sh
sh tests/smoke_core_runtime.sh
sh tests/smoke_unit_fuzz_headers.sh
```

## Parser CLI

The CLI reads one `.azmaidl` file and prints the parsed document plus diagnostics.

```sh
cc -std=c11 -Wall -Wextra -Werror -I. AzmaIDL.c Main.c -o azmaidl
./azmaidl path/to/input.azmaidl
```

Exit status:

- `0`: parse succeeded
- `1`: parse failed
- `2`: bad usage or file read error

## Docs

Docs rendering chooses the first available supported renderer from `pandoc`, `marked`, or `markdown`.

```sh
sh docs/detect_renderer.sh
cmake --build build --target docs-html
```

## Unit tests

Use `AzmaUnit.h` for small self-registering tests.

Typical pattern:

```c
#include "AzmaUnit.h"

AZMA_TEST(example_case) {
    AZMA_EXPECT(1 + 1 == 2);
}

int main(int argc, char **argv) {
    return azma_unit_main(argc, argv);
}
```

## Fuzzing

Use `AzmaFuzz.h` for deterministic mutation-based harnesses.

Typical pattern:

```c
#include "AzmaFuzz.h"

static AzmaStatus target(void *user, const uint8_t *data, size_t size) {
    (void)user;
    (void)data;
    (void)size;
    return AZMA_STATUS_OK;
}
```

## AzmaTest skill

The agent skill lives in `extra/azmatest-skill/`.

Use it when you want the repo to generate or improve:

- unit tests
- fuzz harnesses
- safe edit scripts
- build/test helpers

Start with:

```sh
cat extra/azmatest-skill/SKILL.md
```

## Toolchain helpers

- `toolchain/AnalyzeSarif.py`: SARIF inspection
- `toolchain/SARIF2YAML.py`: SARIF-to-YAML conversion

## Recommended workflow

1. Build the project.
2. Run the smoke scripts.
3. Parse one valid and one invalid sample.
4. Render docs.
5. Add or update tests with the AzmaTest skill.

## Generating Bindings

To generate a binding with the help SWIG, run `bash bindings/GenerateBindings.sh <language name> [--name] --output --xfeats XFEAT+`.

The see a list of XFeatures, see `bindings/XFeats.yaml`.

## Troubleshooting

- Missing docs renderer: install `pandoc`, `marked`, or `markdown`.
- Build failures: rerun with `-DAZMA_ENABLE_WERROR=OFF` if your local compiler is stricter than the repo defaults.
- Parse failures: inspect diagnostics printed by `Main.c`.


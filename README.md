# hs-onnxruntime-genai

Haskell bindings to [microsoft/onnxruntime-genai](https://github.com/microsoft/onnxruntime-genai) **v0.7.x** — the generative-AI extensions for ONNX Runtime.

Provides:

| Module                     | Description                                    |
|----------------------------|------------------------------------------------|
| `OnnxRuntimeGenAI`         | Re-exports the high-level API + types          |
| `OnnxRuntimeGenAI.API`     | Exception-safe managed API (`with*` brackets)  |
| `OnnxRuntimeGenAI.Raw`     | Thin `foreign import ccall` bindings           |
| `OnnxRuntimeGenAI.Types`   | Opaque C types and `OgaElementType` enum       |

## Prerequisites

1. **onnxruntime-genai ≥ 0.7.0** shared library (`libonnxruntime-genai.so`)
   installed and visible to the linker.

2. **GHC ≥ 9.4** (tested with 9.8 and 9.10).

3. For **AMD XDNA NPU** execution:
   - Linux kernel ≥ 6.18.7 with the in-tree `amdxdna` driver loaded.
   - AMD Ryzen AI Software (provides VitisAI / QNN execution providers).
   - NPU firmware installed per the Ryzen AI Software documentation.

## Building

### Cabal

```bash
# If the library is in a non-standard location:
cat &gt; cabal.project.local &lt;&lt; &#x27;EOF&#x27;
package hs-onnxruntime-genai
  extra-lib-dirs:     /opt/onnxruntime-genai/lib
  extra-include-dirs: /opt/onnxruntime-genai/include
EOF

cabal build all
```

### Stack

```bash
# extra-lib-dirs / extra-include-dirs are already in stack.yaml;
# adjust paths to match your installation.
stack build
```

## Running the example

```bash
# CPU
cabal run oga-generate-example -- ./phi-3-mini &quot;Explain monads in one paragraph.&quot;

# AMD XDNA NPU
cabal run oga-generate-example -- ./phi-3-mini-npu &quot;Explain monads in one paragraph.&quot; --npu
```

The model directory must contain `genai_config.json` and the ONNX model
weights (see the OGA documentation for model preparation).

## Quick API tour

```haskell
{-# LANGUAGE OverloadedStrings #-}
import OnnxRuntimeGenAI

main :: IO ()
main = do
  -- Load model configured for NPU execution
  withConfiguredModel &quot;path/to/model&quot; (\cfg -&gt; do
      configClearProviders cfg
      configAppendProvider cfg &quot;VitisAIEP&quot;
    ) $ \model -&gt;
    withTokenizer model $ \tok -&gt; do
      -- One-shot generation
      output &lt;- generateText model tok &quot;Hello, world!&quot; 512
      print output

      -- Streaming generation
      streamGenerateText model tok &quot;Tell me a joke.&quot; 256 putStr

  shutdown
```

## Thread safety

OGA objects are **not** thread-safe. When compiling with `-threaded`,
ensure that all operations on a given `Model` / `Generator` /
`Tokenizer` are performed from a single Haskell thread, or serialised
externally.

## License

MIT


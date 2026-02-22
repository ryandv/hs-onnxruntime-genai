-- | Opaque C types for onnxruntime-genai 0.7.x.
module OnnxRuntimeGenAI.Types
  ( OgaModel
  , OgaConfig
  , OgaGeneratorParams
  , OgaGenerator
  , OgaTokenizer
  , OgaTokenizerStream
  , OgaSequences
  , OgaTensor
  , OgaNamedTensors
  , OgaMultiModalProcessor
  , OgaImages
  , OgaAudios
  , OgaAdapters
  , OgaRuntimeSettings
  , OgaResult
  , OgaStringArray
  , OgaElementType
  ) where

import Foreign.C.Types (CInt)

-- Opaque C types (phantom types for type-safe pointers).
-- None of these have Haskell-side constructors; they exist
-- solely to parameterise 'Ptr'.
data OgaModel
data OgaConfig
data OgaGeneratorParams
data OgaGenerator
data OgaTokenizer
data OgaTokenizerStream
data OgaSequences
data OgaTensor
data OgaNamedTensors
data OgaMultiModalProcessor
data OgaImages
data OgaAudios              -- NEW in 0.7.x
data OgaAdapters
data OgaRuntimeSettings     -- NEW in 0.7.x
data OgaResult
data OgaStringArray         -- NEW in 0.7.x

-- | Element-type enum for 'OgaCreateTensor'.
type OgaElementType = CInt


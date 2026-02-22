{-# LANGUAGE ForeignFunctionInterface #-}

-- | Raw FFI bindings to the onnxruntime-genai 0.7.x C API.
--
--   Every binding corresponds exactly to a symbol exported by
--   @libonnxruntime-genai.so@ as declared in @ort_genai_c.h@.
module OnnxRuntimeGenAI.Raw
  ( -- * Result / error
    c_OgaResultGetError
  , c_OgaDestroyResult
    -- * Global
  , c_OgaShutdown
  , c_OgaSetCurrentGpuDeviceId
  , c_OgaGetCurrentGpuDeviceId
    -- * Logging
  , c_OgaSetLogBool
  , c_OgaSetLogString
    -- * Model
  , c_OgaCreateModel
  , c_OgaCreateModelFromConfig
  , c_OgaDestroyModel
    -- * Config
  , c_OgaCreateConfig
  , c_OgaDestroyConfig
  , c_OgaConfigClearProviders
  , c_OgaConfigAppendProvider
  , c_OgaConfigSetProviderOption
  , c_OgaConfigOverlay
    -- * Generator parameters
  , c_OgaCreateGeneratorParams
  , c_OgaDestroyGeneratorParams
  , c_OgaGeneratorParamsSetSearchNumber
  , c_OgaGeneratorParamsSetSearchBool
    -- * Generator
  , c_OgaCreateGenerator
  , c_OgaDestroyGenerator
  , c_OgaGenerator_IsDone
  , c_OgaGenerator_AppendTokens
  , c_OgaGenerator_AppendTokenSequences
  , c_OgaGenerator_GenerateNextToken
  , c_OgaGenerator_GetSequenceCount
  , c_OgaGenerator_GetSequenceData
  , c_OgaGenerator_GetOutput
  , c_OgaGenerator_SetRuntimeOption
    -- * Sequences
  , c_OgaCreateSequences
  , c_OgaDestroySequences
  , c_OgaSequencesCount
  , c_OgaSequencesGetSequenceCount
  , c_OgaSequencesGetSequenceData
    -- * Tokenizer
  , c_OgaCreateTokenizer
  , c_OgaDestroyTokenizer
  , c_OgaTokenizerEncode
  , c_OgaTokenizerEncodeBatch
  , c_OgaTokenizerDecode
  , c_OgaTokenizerDecodeBatch
  , c_OgaTokenizerToTokenId
    -- * Tokenizer stream
  , c_OgaCreateTokenizerStream
  , c_OgaCreateTokenizerStreamFromProcessor
  , c_OgaDestroyTokenizerStream
  , c_OgaTokenizerStreamDecode
    -- * Tensor
  , c_OgaDestroyTensor
  , c_OgaTensorGetType
  , c_OgaTensorGetData
  , c_OgaTensorGetShape
    -- * String helpers
  , c_OgaDestroyString
  , c_OgaDestroyStringArray
    -- * Multi-modal processor
  , c_OgaCreateMultiModalProcessor
  , c_OgaDestroyMultiModalProcessor
  , c_OgaProcessorProcessImages
  , c_OgaProcessorProcessAudios
  , c_OgaProcessorProcessImagesAndAudios
  , c_OgaProcessorDecode
  , c_OgaDestroyNamedTensors
    -- * Images
  , c_OgaLoadImage
  , c_OgaDestroyImages
    -- * Audios
  , c_OgaLoadAudio
  , c_OgaLoadAudios
  , c_OgaDestroyAudios
    -- * Adapters (LoRA)
  , c_OgaCreateAdapters
  , c_OgaDestroyAdapters
  , c_OgaLoadAdapter
  , c_OgaSetActiveAdapter
    -- * Runtime settings
  , c_OgaCreateRuntimeSettings
  , c_OgaDestroyRuntimeSettings
  , c_OgaRuntimeSettingsSetHandle
  ) where

import Foreign          (Ptr)
import Foreign.C.Types  (CBool(..), CDouble(..), CInt(..), CSize(..))
import Foreign.C.String (CString)
import Data.Int         (Int32, Int64)

import OnnxRuntimeGenAI.Types

-- =================================================================
-- Result / error
-- =================================================================

foreign import ccall "OgaResultGetError"
  c_OgaResultGetError :: Ptr OgaResult -> IO CString

foreign import ccall "OgaDestroyResult"
  c_OgaDestroyResult :: Ptr OgaResult -> IO ()

-- =================================================================
-- Global
-- =================================================================

foreign import ccall "OgaShutdown"
  c_OgaShutdown :: IO ()

foreign import ccall "OgaSetCurrentGpuDeviceId"
  c_OgaSetCurrentGpuDeviceId :: CInt -> IO (Ptr OgaResult)      -- NEW

foreign import ccall "OgaGetCurrentGpuDeviceId"
  c_OgaGetCurrentGpuDeviceId :: Ptr CInt -> IO (Ptr OgaResult)  -- NEW

-- =================================================================
-- Logging                                                     NEW
-- =================================================================

foreign import ccall "OgaSetLogBool"
  c_OgaSetLogBool :: CString -> CBool -> IO (Ptr OgaResult)

foreign import ccall "OgaSetLogString"
  c_OgaSetLogString :: CString -> CString -> IO (Ptr OgaResult)

-- =================================================================
-- Model
-- =================================================================

foreign import ccall "OgaCreateModel"
  c_OgaCreateModel :: CString -> Ptr (Ptr OgaModel) -> IO (Ptr OgaResult)

foreign import ccall "OgaCreateModelFromConfig"
  c_OgaCreateModelFromConfig :: Ptr OgaConfig -> Ptr (Ptr OgaModel) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyModel"
  c_OgaDestroyModel :: Ptr OgaModel -> IO ()

-- =================================================================
-- Config
-- =================================================================

foreign import ccall "OgaCreateConfig"
  c_OgaCreateConfig :: CString -> Ptr (Ptr OgaConfig) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyConfig"
  c_OgaDestroyConfig :: Ptr OgaConfig -> IO ()

foreign import ccall "OgaConfigClearProviders"
  c_OgaConfigClearProviders :: Ptr OgaConfig -> IO (Ptr OgaResult)

foreign import ccall "OgaConfigAppendProvider"
  c_OgaConfigAppendProvider :: Ptr OgaConfig -> CString -> IO (Ptr OgaResult)

foreign import ccall "OgaConfigSetProviderOption"
  c_OgaConfigSetProviderOption :: Ptr OgaConfig -> CString -> CString -> CString -> IO (Ptr OgaResult)

foreign import ccall "OgaConfigOverlay"                          -- NEW
  c_OgaConfigOverlay :: Ptr OgaConfig -> CString -> IO (Ptr OgaResult)

-- =================================================================
-- Generator parameters (search config only in 0.7.x)
-- =================================================================

foreign import ccall "OgaCreateGeneratorParams"
  c_OgaCreateGeneratorParams :: Ptr OgaModel -> Ptr (Ptr OgaGeneratorParams) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyGeneratorParams"
  c_OgaDestroyGeneratorParams :: Ptr OgaGeneratorParams -> IO ()

foreign import ccall "OgaGeneratorParamsSetSearchNumber"
  c_OgaGeneratorParamsSetSearchNumber :: Ptr OgaGeneratorParams -> CString -> CDouble -> IO (Ptr OgaResult)

foreign import ccall "OgaGeneratorParamsSetSearchBool"
  c_OgaGeneratorParamsSetSearchBool :: Ptr OgaGeneratorParams -> CString -> CBool -> IO (Ptr OgaResult)

-- =================================================================
-- Generator
-- =================================================================

foreign import ccall "OgaCreateGenerator"
  c_OgaCreateGenerator :: Ptr OgaModel -> Ptr OgaGeneratorParams -> Ptr (Ptr OgaGenerator) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyGenerator"
  c_OgaDestroyGenerator :: Ptr OgaGenerator -> IO ()

foreign import ccall "OgaGenerator_IsDone"
  c_OgaGenerator_IsDone :: Ptr OgaGenerator -> IO CBool          -- CHANGED: was IO CInt

foreign import ccall "OgaGenerator_AppendTokens"
  c_OgaGenerator_AppendTokens :: Ptr OgaGenerator -> Ptr Int32 -> CSize -> IO (Ptr OgaResult)

foreign import ccall "OgaGenerator_AppendTokenSequences"
  c_OgaGenerator_AppendTokenSequences :: Ptr OgaGenerator -> Ptr OgaSequences -> IO (Ptr OgaResult)

foreign import ccall "OgaGenerator_GenerateNextToken"
  c_OgaGenerator_GenerateNextToken :: Ptr OgaGenerator -> IO (Ptr OgaResult)

foreign import ccall "OgaGenerator_GetSequenceCount"
  c_OgaGenerator_GetSequenceCount :: Ptr OgaGenerator -> CSize -> IO CSize

foreign import ccall "OgaGenerator_GetSequenceData"
  c_OgaGenerator_GetSequenceData :: Ptr OgaGenerator -> CSize -> IO (Ptr Int32)

foreign import ccall "OgaGenerator_GetOutput"
  c_OgaGenerator_GetOutput :: Ptr OgaGenerator -> CString -> Ptr (Ptr OgaTensor) -> IO (Ptr OgaResult)

foreign import ccall "OgaGenerator_SetRuntimeOption"             -- NEW
  c_OgaGenerator_SetRuntimeOption :: Ptr OgaGenerator -> CString -> CString -> IO (Ptr OgaResult)

-- =================================================================
-- Sequences
-- =================================================================

foreign import ccall "OgaCreateSequences"                        -- NEW
  c_OgaCreateSequences :: Ptr (Ptr OgaSequences) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroySequences"
  c_OgaDestroySequences :: Ptr OgaSequences -> IO ()

foreign import ccall "OgaSequencesCount"
  c_OgaSequencesCount :: Ptr OgaSequences -> IO CSize

foreign import ccall "OgaSequencesGetSequenceCount"
  c_OgaSequencesGetSequenceCount :: Ptr OgaSequences -> CSize -> IO CSize

foreign import ccall "OgaSequencesGetSequenceData"
  c_OgaSequencesGetSequenceData :: Ptr OgaSequences -> CSize -> IO (Ptr Int32)

-- =================================================================
-- Tokenizer
-- =================================================================

foreign import ccall "OgaCreateTokenizer"
  c_OgaCreateTokenizer :: Ptr OgaModel -> Ptr (Ptr OgaTokenizer) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyTokenizer"
  c_OgaDestroyTokenizer :: Ptr OgaTokenizer -> IO ()

-- | CHANGED in 0.7.x: third param was @OgaSequences**@ (out-pointer),
--   now @OgaSequences*@ (pre-allocated via 'c_OgaCreateSequences').
--   This was the cause of the segmentation fault.
foreign import ccall "OgaTokenizerEncode"
  c_OgaTokenizerEncode :: Ptr OgaTokenizer -> CString -> Ptr OgaSequences -> IO (Ptr OgaResult)

foreign import ccall "OgaTokenizerEncodeBatch"                   -- NEW
  c_OgaTokenizerEncodeBatch :: Ptr OgaTokenizer -> Ptr CString -> CSize -> Ptr (Ptr OgaTensor) -> IO (Ptr OgaResult)

foreign import ccall "OgaTokenizerDecode"
  c_OgaTokenizerDecode :: Ptr OgaTokenizer -> Ptr Int32 -> CSize -> Ptr CString -> IO (Ptr OgaResult)

foreign import ccall "OgaTokenizerDecodeBatch"                   -- NEW
  c_OgaTokenizerDecodeBatch :: Ptr OgaTokenizer -> Ptr OgaTensor -> Ptr (Ptr OgaStringArray) -> IO (Ptr OgaResult)

foreign import ccall "OgaTokenizerToTokenId"                     -- NEW
  c_OgaTokenizerToTokenId :: Ptr OgaTokenizer -> CString -> Ptr Int32 -> IO (Ptr OgaResult)

-- =================================================================
-- Tokenizer stream
-- =================================================================

foreign import ccall "OgaCreateTokenizerStream"
  c_OgaCreateTokenizerStream :: Ptr OgaTokenizer -> Ptr (Ptr OgaTokenizerStream) -> IO (Ptr OgaResult)

foreign import ccall "OgaCreateTokenizerStreamFromProcessor"     -- NEW
  c_OgaCreateTokenizerStreamFromProcessor :: Ptr OgaMultiModalProcessor -> Ptr (Ptr OgaTokenizerStream) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyTokenizerStream"
  c_OgaDestroyTokenizerStream :: Ptr OgaTokenizerStream -> IO ()

foreign import ccall "OgaTokenizerStreamDecode"
  c_OgaTokenizerStreamDecode :: Ptr OgaTokenizerStream -> Int32 -> Ptr CString -> IO (Ptr OgaResult)

-- =================================================================
-- Tensor                                                      NEW
-- =================================================================

foreign import ccall "OgaDestroyTensor"
  c_OgaDestroyTensor :: Ptr OgaTensor -> IO ()

foreign import ccall "OgaTensorGetType"
  c_OgaTensorGetType :: Ptr OgaTensor -> Ptr OgaElementType -> IO (Ptr OgaResult)

foreign import ccall "OgaTensorGetData"
  c_OgaTensorGetData :: Ptr OgaTensor -> Ptr (Ptr ()) -> IO (Ptr OgaResult)

foreign import ccall "OgaTensorGetShape"
  c_OgaTensorGetShape :: Ptr OgaTensor -> Ptr (Ptr Int64) -> Ptr CSize -> IO (Ptr OgaResult)

-- =================================================================
-- String helpers
-- =================================================================

foreign import ccall "OgaDestroyString"
  c_OgaDestroyString :: CString -> IO ()

foreign import ccall "OgaDestroyStringArray"                     -- NEW
  c_OgaDestroyStringArray :: Ptr OgaStringArray -> IO ()

foreign import ccall "OgaStringArrayCount"                       -- NEW
  c_OgaStringArrayCount :: Ptr OgaStringArray -> IO CSize

foreign import ccall "OgaStringArrayGetItem"                     -- NEW
  c_OgaStringArrayGetItem :: Ptr OgaStringArray -> CSize -> IO CString

-- =================================================================
-- Multi-modal processor
-- =================================================================

foreign import ccall "OgaCreateMultiModalProcessor"
  c_OgaCreateMultiModalProcessor :: Ptr OgaModel -> Ptr (Ptr OgaMultiModalProcessor) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyMultiModalProcessor"
  c_OgaDestroyMultiModalProcessor :: Ptr OgaMultiModalProcessor -> IO ()

foreign import ccall "OgaProcessorProcessImages"
  c_OgaProcessorProcessImages :: Ptr OgaMultiModalProcessor -> CString -> Ptr OgaImages -> Ptr (Ptr OgaNamedTensors) -> IO (Ptr OgaResult)

foreign import ccall "OgaProcessorProcessAudios"                 -- NEW
  c_OgaProcessorProcessAudios :: Ptr OgaMultiModalProcessor -> Ptr OgaAudios -> Ptr (Ptr OgaNamedTensors) -> IO (Ptr OgaResult)

foreign import ccall "OgaProcessorProcessImagesAndAudios"        -- NEW
  c_OgaProcessorProcessImagesAndAudios :: Ptr OgaMultiModalProcessor -> CString -> Ptr OgaImages -> Ptr OgaAudios -> Ptr (Ptr OgaNamedTensors) -> IO (Ptr OgaResult)

foreign import ccall "OgaProcessorDecode"                        -- NEW
  c_OgaProcessorDecode :: Ptr OgaMultiModalProcessor -> Ptr Int32 -> CSize -> Ptr CString -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyNamedTensors"
  c_OgaDestroyNamedTensors :: Ptr OgaNamedTensors -> IO ()

-- =================================================================
-- Images
-- =================================================================

foreign import ccall "OgaLoadImage"
  c_OgaLoadImage :: CString -> Ptr (Ptr OgaImages) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyImages"
  c_OgaDestroyImages :: Ptr OgaImages -> IO ()

-- =================================================================
-- Audios                                                      NEW
-- =================================================================

foreign import ccall "OgaLoadAudio"
  c_OgaLoadAudio :: CString -> Ptr (Ptr OgaAudios) -> IO (Ptr OgaResult)

foreign import ccall "OgaLoadAudios"
  c_OgaLoadAudios :: Ptr CString -> CSize -> Ptr (Ptr OgaAudios) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyAudios"
  c_OgaDestroyAudios :: Ptr OgaAudios -> IO ()

-- =================================================================
-- Adapters (LoRA)
-- =================================================================

foreign import ccall "OgaCreateAdapters"
  c_OgaCreateAdapters :: Ptr OgaModel -> Ptr (Ptr OgaAdapters) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyAdapters"
  c_OgaDestroyAdapters :: Ptr OgaAdapters -> IO ()

foreign import ccall "OgaLoadAdapter"
  c_OgaLoadAdapter :: Ptr OgaAdapters -> CString -> CString -> IO (Ptr OgaResult)

foreign import ccall "OgaSetActiveAdapter"
  c_OgaSetActiveAdapter :: Ptr OgaGenerator -> Ptr OgaAdapters -> CString -> IO (Ptr OgaResult)

-- =================================================================
-- Runtime settings                                            NEW
-- =================================================================

foreign import ccall "OgaCreateRuntimeSettings"
  c_OgaCreateRuntimeSettings :: Ptr (Ptr OgaRuntimeSettings) -> IO (Ptr OgaResult)

foreign import ccall "OgaDestroyRuntimeSettings"
  c_OgaDestroyRuntimeSettings :: Ptr OgaRuntimeSettings -> IO ()

foreign import ccall "OgaRuntimeSettingsSetHandle"
  c_OgaRuntimeSettingsSetHandle :: Ptr OgaRuntimeSettings -> CString -> Ptr () -> IO (Ptr OgaResult)


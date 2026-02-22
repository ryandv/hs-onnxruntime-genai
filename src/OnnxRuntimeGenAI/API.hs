{-# LANGUAGE OverloadedStrings #-}

-- | High-level, exception-safe API for onnxruntime-genai 0.7.x.
--
--   0.7.x lifecycle:
--     1. Create 'GeneratorParams' (search config only)
--     2. Create 'Generator' from model + params
--     3. Append tokens/sequences to the 'Generator'
--     4. Loop 'generateNextToken' until 'isDone'
module OnnxRuntimeGenAI.API
  ( -- * Exceptions
    OgaException (..)
    -- * Managed wrapper types
  , Model (..)
  , Config (..)
  , GeneratorParams (..)
  , Generator (..)
  , Tokenizer (..)
  , TokenizerStream (..)
  , Sequences (..)
  , Tensor (..)
  , NamedTensors (..)
  , MultiModalProcessor (..)
  , Images (..)
  , Audios (..)
  , Adapters (..)
  , RuntimeSettings (..)
  , StringArray (..)
    -- * Global lifecycle
  , shutdown
  , setCurrentGpuDeviceId
  , getCurrentGpuDeviceId
    -- * Logging
  , setLogBool
  , setLogString
    -- * Model
  , createModel
  , destroyModel
  , withModel
    -- * Config-based model creation
  , createConfig
  , destroyConfig
  , withConfig
  , configClearProviders
  , configAppendProvider
  , configSetProviderOption
  , configOverlay
  , createModelFromConfig
  , withConfiguredModel
    -- * Generator parameters
  , createGeneratorParams
  , destroyGeneratorParams
  , withGeneratorParams
  , setSearchNumber
  , setSearchBool
    -- * Generator
  , createGenerator
  , destroyGenerator
  , withGenerator
  , appendTokens
  , appendTokenSequences
  , isDone
  , generateNextToken
  , generatorSequenceLength
  , generatorSequenceTokens
  , generatorLastToken
  , generatorGetOutput
  , generatorSetRuntimeOption
    -- * Sequences
  , createSequences
  , destroySequences
  , withSequences
  , sequencesCount
  , sequenceLength
  , sequenceTokens
    -- * Tokenizer
  , createTokenizer
  , destroyTokenizer
  , withTokenizer
  , encode
  , decode
  , tokenToId
    -- * Tokenizer stream
  , createTokenizerStream
  , createTokenizerStreamFromProcessor
  , destroyTokenizerStream
  , withTokenizerStream
  , streamDecode
    -- * Tensor
  , destroyTensor
    -- * String array
  , destroyStringArray
    -- * Multi-modal
  , createMultiModalProcessor
  , destroyMultiModalProcessor
  , withMultiModalProcessor
  , processImages
  , processAudios
  , loadImage
  , destroyImages
  , loadAudio
  , destroyAudios
  , destroyNamedTensors
    -- * Adapters (LoRA)
  , createAdapters
  , destroyAdapters
  , withAdapters
  , loadAdapter
  , setActiveAdapter
    -- * Runtime settings
  , createRuntimeSettings
  , destroyRuntimeSettings
  , runtimeSettingsSetHandle
    -- * Convenience helpers
  , generateText
  , streamGenerateText
  ) where

import Control.Exception   (Exception, bracket, throwIO)
import Control.Monad       (unless)
import Data.Int            (Int32)
import Data.Text           (Text)
import Data.Typeable       (Typeable)
import Foreign
  ( Ptr, nullPtr, alloca, peek, peekArray, peekElemOff, withArrayLen )
import Foreign.C
  ( withCString, peekCString, CBool )

import qualified Data.Text as T

import OnnxRuntimeGenAI.Types
import OnnxRuntimeGenAI.Raw

-- =================================================================
-- Exception
-- =================================================================

data OgaException = OgaException !Text
  deriving (Show, Typeable)

instance Exception OgaException

checkResult :: Ptr OgaResult -> IO ()
checkResult ptr
  | ptr == nullPtr = return ()
  | otherwise = do
      cstr <- c_OgaResultGetError ptr
      msg  <- peekCString cstr
      c_OgaDestroyResult ptr
      throwIO $! OgaException (T.pack msg)

-- =================================================================
-- Newtypes
-- =================================================================

newtype Model               = Model               { unsafeModelPtr               :: Ptr OgaModel }
newtype Config              = Config              { unsafeConfigPtr              :: Ptr OgaConfig }
newtype GeneratorParams     = GeneratorParams     { unsafeGeneratorParamsPtr     :: Ptr OgaGeneratorParams }
newtype Generator           = Generator           { unsafeGeneratorPtr           :: Ptr OgaGenerator }
newtype Tokenizer           = Tokenizer           { unsafeTokenizerPtr           :: Ptr OgaTokenizer }
newtype TokenizerStream     = TokenizerStream     { unsafeTokenizerStreamPtr     :: Ptr OgaTokenizerStream }
newtype Sequences           = Sequences           { unsafeSequencesPtr           :: Ptr OgaSequences }
newtype Tensor              = Tensor              { unsafeTensorPtr              :: Ptr OgaTensor }
newtype NamedTensors        = NamedTensors        { unsafeNamedTensorsPtr        :: Ptr OgaNamedTensors }
newtype MultiModalProcessor = MultiModalProcessor { unsafeMultiModalProcessorPtr :: Ptr OgaMultiModalProcessor }
newtype Images              = Images              { unsafeImagesPtr              :: Ptr OgaImages }
newtype Audios              = Audios              { unsafeAudiosPtr              :: Ptr OgaAudios }
newtype Adapters            = Adapters            { unsafeAdaptersPtr            :: Ptr OgaAdapters }
newtype RuntimeSettings     = RuntimeSettings     { unsafeRuntimeSettingsPtr     :: Ptr OgaRuntimeSettings }
newtype StringArray         = StringArray         { unsafeStringArrayPtr         :: Ptr OgaStringArray }

-- =================================================================
-- Global lifecycle
-- =================================================================

shutdown :: IO ()
shutdown = c_OgaShutdown

setCurrentGpuDeviceId :: Int -> IO ()
setCurrentGpuDeviceId d =
  checkResult =<< c_OgaSetCurrentGpuDeviceId (fromIntegral d)

getCurrentGpuDeviceId :: IO Int
getCurrentGpuDeviceId =
  alloca $ \p -> do
    checkResult =<< c_OgaGetCurrentGpuDeviceId p
    fromIntegral <$> peek p

-- =================================================================
-- Logging
-- =================================================================

setLogBool :: Text -> Bool -> IO ()
setLogBool name val =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaSetLogBool cn (if val then 1 else 0)

setLogString :: Text -> Text -> IO ()
setLogString name val =
  withCString (T.unpack name) $ \cn ->
    withCString (T.unpack val) $ \cv ->
      checkResult =<< c_OgaSetLogString cn cv

-- =================================================================
-- Model
-- =================================================================

createModel :: FilePath -> IO Model
createModel path =
  alloca $ \pptr ->
    withCString path $ \cpath -> do
      checkResult =<< c_OgaCreateModel cpath pptr
      Model <$> peek pptr

destroyModel :: Model -> IO ()
destroyModel (Model p) = c_OgaDestroyModel p

withModel :: FilePath -> (Model -> IO a) -> IO a
withModel path = bracket (createModel path) destroyModel

-- =================================================================
-- Config
-- =================================================================

createConfig :: FilePath -> IO Config
createConfig path =
  alloca $ \pptr ->
    withCString path $ \cpath -> do
      checkResult =<< c_OgaCreateConfig cpath pptr
      Config <$> peek pptr

destroyConfig :: Config -> IO ()
destroyConfig (Config p) = c_OgaDestroyConfig p

withConfig :: FilePath -> (Config -> IO a) -> IO a
withConfig path = bracket (createConfig path) destroyConfig

configClearProviders :: Config -> IO ()
configClearProviders (Config p) =
  checkResult =<< c_OgaConfigClearProviders p

configAppendProvider :: Config -> Text -> IO ()
configAppendProvider (Config p) name =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaConfigAppendProvider p cn

configSetProviderOption :: Config -> Text -> Text -> Text -> IO ()
configSetProviderOption (Config p) prov key val =
  withCString (T.unpack prov) $ \cp ->
    withCString (T.unpack key) $ \ck ->
      withCString (T.unpack val) $ \cv ->
        checkResult =<< c_OgaConfigSetProviderOption p cp ck cv

-- | Overlay a JSON string onto the config (e.g. to override search params).
configOverlay :: Config -> Text -> IO ()
configOverlay (Config p) json =
  withCString (T.unpack json) $ \cj ->
    checkResult =<< c_OgaConfigOverlay p cj

createModelFromConfig :: Config -> IO Model
createModelFromConfig (Config cp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateModelFromConfig cp pptr
    Model <$> peek pptr

withConfiguredModel
  :: FilePath
  -> (Config -> IO ())
  -> (Model -> IO a)
  -> IO a
withConfiguredModel path setup action =
  withConfig path $ \cfg -> do
    setup cfg
    bracket (createModelFromConfig cfg) destroyModel action

-- =================================================================
-- Generator parameters (search config only in 0.7.x)
-- =================================================================

createGeneratorParams :: Model -> IO GeneratorParams
createGeneratorParams (Model mp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateGeneratorParams mp pptr
    GeneratorParams <$> peek pptr

destroyGeneratorParams :: GeneratorParams -> IO ()
destroyGeneratorParams (GeneratorParams p) = c_OgaDestroyGeneratorParams p

withGeneratorParams :: Model -> (GeneratorParams -> IO a) -> IO a
withGeneratorParams m = bracket (createGeneratorParams m) destroyGeneratorParams

setSearchNumber :: GeneratorParams -> Text -> Double -> IO ()
setSearchNumber (GeneratorParams p) name val =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaGeneratorParamsSetSearchNumber p cn (realToFrac val)

setSearchBool :: GeneratorParams -> Text -> Bool -> IO ()
setSearchBool (GeneratorParams p) name val =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaGeneratorParamsSetSearchBool p cn (if val then 1 else 0)

-- =================================================================
-- Generator
-- =================================================================

createGenerator :: Model -> GeneratorParams -> IO Generator
createGenerator (Model mp) (GeneratorParams pp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateGenerator mp pp pptr
    Generator <$> peek pptr

destroyGenerator :: Generator -> IO ()
destroyGenerator (Generator p) = c_OgaDestroyGenerator p

withGenerator :: Model -> GeneratorParams -> (Generator -> IO a) -> IO a
withGenerator m p = bracket (createGenerator m p) destroyGenerator

appendTokens :: Generator -> [Int32] -> IO ()
appendTokens (Generator p) toks =
  withArrayLen toks $ \len arr ->
    checkResult =<< c_OgaGenerator_AppendTokens p arr (fromIntegral len)

appendTokenSequences :: Generator -> Sequences -> IO ()
appendTokenSequences (Generator gp) (Sequences sp) =
  checkResult =<< c_OgaGenerator_AppendTokenSequences gp sp

isDone :: Generator -> IO Bool
isDone (Generator p) = (/= 0) <$> c_OgaGenerator_IsDone p

generateNextToken :: Generator -> IO ()
generateNextToken (Generator p) =
  checkResult =<< c_OgaGenerator_GenerateNextToken p

generatorSequenceLength :: Generator -> Int -> IO Int
generatorSequenceLength (Generator p) idx =
  fromIntegral <$> c_OgaGenerator_GetSequenceCount p (fromIntegral idx)

generatorSequenceTokens :: Generator -> Int -> IO [Int32]
generatorSequenceTokens gen idx = do
  len  <- generatorSequenceLength gen idx
  dptr <- c_OgaGenerator_GetSequenceData (unsafeGeneratorPtr gen) (fromIntegral idx)
  peekArray len dptr

generatorLastToken :: Generator -> Int -> IO Int32
generatorLastToken gen idx = do
  len  <- generatorSequenceLength gen idx
  dptr <- c_OgaGenerator_GetSequenceData (unsafeGeneratorPtr gen) (fromIntegral idx)
  peekElemOff dptr (len - 1)

generatorGetOutput :: Generator -> Text -> IO Tensor
generatorGetOutput (Generator p) name =
  alloca $ \pptr ->
    withCString (T.unpack name) $ \cn -> do
      checkResult =<< c_OgaGenerator_GetOutput p cn pptr
      Tensor <$> peek pptr

generatorSetRuntimeOption :: Generator -> Text -> Text -> IO ()
generatorSetRuntimeOption (Generator p) key val =
  withCString (T.unpack key) $ \ck ->
    withCString (T.unpack val) $ \cv ->
      checkResult =<< c_OgaGenerator_SetRuntimeOption p ck cv

-- =================================================================
-- Sequences
-- =================================================================

-- | Create an empty 'Sequences' container.
--   Required in 0.7.x because 'encode' no longer allocates one.
createSequences :: IO Sequences
createSequences =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateSequences pptr
    Sequences <$> peek pptr

destroySequences :: Sequences -> IO ()
destroySequences (Sequences p) = c_OgaDestroySequences p

withSequences :: IO Sequences -> (Sequences -> IO a) -> IO a
withSequences mk = bracket mk destroySequences

sequencesCount :: Sequences -> IO Int
sequencesCount (Sequences p) = fromIntegral <$> c_OgaSequencesCount p

sequenceLength :: Sequences -> Int -> IO Int
sequenceLength (Sequences p) idx =
  fromIntegral <$> c_OgaSequencesGetSequenceCount p (fromIntegral idx)

sequenceTokens :: Sequences -> Int -> IO [Int32]
sequenceTokens seqs idx = do
  len  <- sequenceLength seqs idx
  dptr <- c_OgaSequencesGetSequenceData (unsafeSequencesPtr seqs) (fromIntegral idx)
  peekArray len dptr

-- =================================================================
-- Tokenizer
-- =================================================================

createTokenizer :: Model -> IO Tokenizer
createTokenizer (Model mp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateTokenizer mp pptr
    Tokenizer <$> peek pptr

destroyTokenizer :: Tokenizer -> IO ()
destroyTokenizer (Tokenizer p) = c_OgaDestroyTokenizer p

withTokenizer :: Model -> (Tokenizer -> IO a) -> IO a
withTokenizer m = bracket (createTokenizer m) destroyTokenizer

-- | Encode text into token-ID sequences.
--
--   CHANGED in 0.7.x: sequences must be pre-allocated via 'createSequences',
--   then populated by @OgaTokenizerEncode@.  The old API allocated internally.
encode :: Tokenizer -> Text -> IO Sequences
encode (Tokenizer tp) txt = do
  seqs <- createSequences
  withCString (T.unpack txt) $ \cs ->
    checkResult =<< c_OgaTokenizerEncode tp cs (unsafeSequencesPtr seqs)
  return seqs

-- | Decode a list of token IDs back into text.
decode :: Tokenizer -> [Int32] -> IO Text
decode (Tokenizer tp) toks =
  withArrayLen toks $ \len arr ->
    alloca $ \outPtr -> do
      checkResult =<< c_OgaTokenizerDecode tp arr (fromIntegral len) outPtr
      cstr <- peek outPtr
      txt  <- T.pack <$> peekCString cstr
      c_OgaDestroyString cstr
      return txt

-- | Convert a single token string to its integer ID.
tokenToId :: Tokenizer -> Text -> IO Int32
tokenToId (Tokenizer tp) str =
  alloca $ \outPtr ->
    withCString (T.unpack str) $ \cs -> do
      checkResult =<< c_OgaTokenizerToTokenId tp cs outPtr
      peek outPtr

-- =================================================================
-- Tokenizer stream
-- =================================================================

createTokenizerStream :: Tokenizer -> IO TokenizerStream
createTokenizerStream (Tokenizer tp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateTokenizerStream tp pptr
    TokenizerStream <$> peek pptr

createTokenizerStreamFromProcessor :: MultiModalProcessor -> IO TokenizerStream
createTokenizerStreamFromProcessor (MultiModalProcessor pp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateTokenizerStreamFromProcessor pp pptr
    TokenizerStream <$> peek pptr

destroyTokenizerStream :: TokenizerStream -> IO ()
destroyTokenizerStream (TokenizerStream p) = c_OgaDestroyTokenizerStream p

withTokenizerStream :: Tokenizer -> (TokenizerStream -> IO a) -> IO a
withTokenizerStream t = bracket (createTokenizerStream t) destroyTokenizerStream

streamDecode :: TokenizerStream -> Int32 -> IO Text
streamDecode (TokenizerStream sp) token =
  alloca $ \outPtr -> do
    checkResult =<< c_OgaTokenizerStreamDecode sp token outPtr
    cstr <- peek outPtr
    T.pack <$> peekCString cstr

-- =================================================================
-- Tensor
-- =================================================================

destroyTensor :: Tensor -> IO ()
destroyTensor (Tensor p) = c_OgaDestroyTensor p

-- =================================================================
-- String array
-- =================================================================

destroyStringArray :: StringArray -> IO ()
destroyStringArray (StringArray p) = c_OgaDestroyStringArray p

-- =================================================================
-- Multi-modal
-- =================================================================

createMultiModalProcessor :: Model -> IO MultiModalProcessor
createMultiModalProcessor (Model mp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateMultiModalProcessor mp pptr
    MultiModalProcessor <$> peek pptr

destroyMultiModalProcessor :: MultiModalProcessor -> IO ()
destroyMultiModalProcessor (MultiModalProcessor p) =
  c_OgaDestroyMultiModalProcessor p

withMultiModalProcessor :: Model -> (MultiModalProcessor -> IO a) -> IO a
withMultiModalProcessor m =
  bracket (createMultiModalProcessor m) destroyMultiModalProcessor

processImages :: MultiModalProcessor -> Text -> Images -> IO NamedTensors
processImages (MultiModalProcessor pp) prompt (Images ip) =
  alloca $ \pptr ->
    withCString (T.unpack prompt) $ \cp -> do
      checkResult =<< c_OgaProcessorProcessImages pp cp ip pptr
      NamedTensors <$> peek pptr

processAudios :: MultiModalProcessor -> Audios -> IO NamedTensors
processAudios (MultiModalProcessor pp) (Audios ap) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaProcessorProcessAudios pp ap pptr
    NamedTensors <$> peek pptr

loadImage :: FilePath -> IO Images
loadImage path =
  alloca $ \pptr ->
    withCString path $ \cp -> do
      checkResult =<< c_OgaLoadImage cp pptr
      Images <$> peek pptr

destroyImages :: Images -> IO ()
destroyImages (Images p) = c_OgaDestroyImages p

loadAudio :: FilePath -> IO Audios
loadAudio path =
  alloca $ \pptr ->
    withCString path $ \cp -> do
      checkResult =<< c_OgaLoadAudio cp pptr
      Audios <$> peek pptr

destroyAudios :: Audios -> IO ()
destroyAudios (Audios p) = c_OgaDestroyAudios p

destroyNamedTensors :: NamedTensors -> IO ()
destroyNamedTensors (NamedTensors p) = c_OgaDestroyNamedTensors p

-- =================================================================
-- Adapters (LoRA)
-- =================================================================

createAdapters :: Model -> IO Adapters
createAdapters (Model mp) =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateAdapters mp pptr
    Adapters <$> peek pptr

destroyAdapters :: Adapters -> IO ()
destroyAdapters (Adapters p) = c_OgaDestroyAdapters p

withAdapters :: Model -> (Adapters -> IO a) -> IO a
withAdapters m = bracket (createAdapters m) destroyAdapters

loadAdapter :: Adapters -> FilePath -> Text -> IO ()
loadAdapter (Adapters ap) path name =
  withCString path $ \cp ->
    withCString (T.unpack name) $ \cn ->
      checkResult =<< c_OgaLoadAdapter ap cp cn

setActiveAdapter :: Generator -> Adapters -> Text -> IO ()
setActiveAdapter (Generator gp) (Adapters ap) name =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaSetActiveAdapter gp ap cn

-- =================================================================
-- Runtime settings
-- =================================================================

createRuntimeSettings :: IO RuntimeSettings
createRuntimeSettings =
  alloca $ \pptr -> do
    checkResult =<< c_OgaCreateRuntimeSettings pptr
    RuntimeSettings <$> peek pptr

destroyRuntimeSettings :: RuntimeSettings -> IO ()
destroyRuntimeSettings (RuntimeSettings p) = c_OgaDestroyRuntimeSettings p

runtimeSettingsSetHandle :: RuntimeSettings -> Text -> Ptr () -> IO ()
runtimeSettingsSetHandle (RuntimeSettings p) name handle =
  withCString (T.unpack name) $ \cn ->
    checkResult =<< c_OgaRuntimeSettingsSetHandle p cn handle

-- =================================================================
-- Convenience helpers
-- =================================================================

-- | One-shot text generation.
generateText :: Model -> Tokenizer -> Text -> Int -> IO Text
generateText model tok prompt maxLength =
  withGeneratorParams model $ \params -> do
    setSearchNumber params "max_length" (fromIntegral maxLength)
    withSequences (encode tok prompt) $ \inputSeqs ->
      withGenerator model params $ \gen -> do
        appendTokenSequences gen inputSeqs
        let loop = do
              done <- isDone gen
              unless done $ do
                generateNextToken gen
                loop
        loop
        tokens <- generatorSequenceTokens gen 0
        decode tok tokens

-- | Streaming text generation with per-token callback.
streamGenerateText
  :: Model -> Tokenizer -> Text -> Int -> (Text -> IO ()) -> IO ()
streamGenerateText model tok prompt maxLength callback =
  withGeneratorParams model $ \params -> do
    setSearchNumber params "max_length" (fromIntegral maxLength)
    withSequences (encode tok prompt) $ \inputSeqs ->
      withGenerator model params $ \gen ->
        withTokenizerStream tok $ \stream -> do
          appendTokenSequences gen inputSeqs
          let loop = do
                done <- isDone gen
                unless done $ do
                  generateNextToken gen
                  token <- generatorLastToken gen 0
                  piece <- streamDecode stream token
                  callback piece
                  loop
          loop


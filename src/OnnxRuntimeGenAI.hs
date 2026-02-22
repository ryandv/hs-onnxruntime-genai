-- | Haskell bindings to the onnxruntime-genai (v0.7.x) C API.
--
--   This module re-exports the high-level managed API from
--   "OnnxRuntimeGenAI.API" together with the types from
--   "OnnxRuntimeGenAI.Types".
--
--   For direct access to the raw FFI imports, use
--   "OnnxRuntimeGenAI.Raw".
module OnnxRuntimeGenAI
  ( -- * Re-exports from "OnnxRuntimeGenAI.API"
    module OnnxRuntimeGenAI.API
    -- * Re-exports from "OnnxRuntimeGenAI.Types"
  , module OnnxRuntimeGenAI.Types
  ) where

import OnnxRuntimeGenAI.API
import OnnxRuntimeGenAI.Types


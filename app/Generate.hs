{-# LANGUAGE OverloadedStrings #-}
module Main where

import System.Environment (getArgs)
import System.IO          (hFlush, stdout, hSetBuffering, BufferMode(..))
import qualified Data.Text    as T
import qualified Data.Text.IO as TIO

import OnnxRuntimeGenAI.API

-- | Wrap the user prompt in the DeepSeek/Llama chat template.
--   Adjust this for other model families.
formatPrompt :: T.Text -> T.Text
formatPrompt userMsg = T.concat
  [ "<|begin_of_text|>"
  , "<|start_header_id|>user<|end_header_id|>\n\n"
  , userMsg
  , "<|eot_id|>"
  , "<|start_header_id|>assistant<|end_header_id|>\n\n"
  ]

main :: IO ()
main = do
  args <- getArgs
  case args of
    [modelDir, prompt] -> run modelDir (T.pack prompt)
    _                  -> putStrLn "Usage: oga-generate-example <model-dir> <prompt>"

run :: FilePath -> T.Text -> IO ()
run modelDir rawPrompt = do
  hSetBuffering stdout LineBuffering
  let prompt = formatPrompt rawPrompt

  TIO.putStrLn $ ">>> " <> rawPrompt
  putStr "<<< "
  hFlush stdout

  withModel modelDir $ \model ->
    withTokenizer model $ \tok ->
      withGeneratorParams model $ \params -> do
        -- Search configuration
        setSearchNumber params "max_length"        4096
        setSearchNumber params "temperature"       0.6
        setSearchNumber params "top_p"             0.9
        setSearchNumber params "repetition_penalty" 1.2
        setSearchBool   params "do_sample"         True

        withSequences (encode tok prompt) $ \inputSeqs ->
          withGenerator model params $ \gen ->
            withTokenizerStream tok $ \stream -> do
              appendTokenSequences gen inputSeqs
              let loop = do
                    done <- isDone gen
                    if done
                      then putStrLn ""
                      else do
                        generateNextToken gen
                        token <- generatorLastToken gen 0
                        piece <- streamDecode stream token
                        TIO.putStr piece
                        hFlush stdout
                        loop
              loop

  shutdown


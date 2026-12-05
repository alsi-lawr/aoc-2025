module Main (main) where

import Data.List (stripPrefix)
import qualified Data.Set as Set
import Numeric (showOct)
import System.Environment (getArgs)
import System.Exit (die)
import Text.Read (readMaybe)

data Button
  = Append Integer
  | Multiply Integer
  | Divide Integer
  | Replace Integer Integer
  | Oct
  | Backspace
  deriving (Show, Eq)

type Display = Integer

apply :: Button -> Display -> Display
apply (Append a) n = read (show n ++ show a)
apply (Multiply a) n = n * a
apply (Divide a) n = n `div` a
apply (Replace a b) n = read (replace (show a) (show b) (show n))
apply Oct n = read (showOct n "")
apply Backspace n = n `div` 10

replace :: String -> String -> String -> String
replace from to = go
  where
    go [] = []
    go s@(c : cs)
      | Just rest <- stripPrefix from s = to ++ go rest
      | otherwise = c : go cs

reachable :: [Button] -> Set.Set Display
reachable buttons =
  iterate step (Set.singleton 0) !! 3
  where
    step ns =
      Set.fromList
        [ apply b n
        | n <- Set.toList ns,
          b <- buttons
        ]

parseButtons :: String -> Either String [Button]
parseButtons = traverse parseButton . words

parseButton :: String -> Either String Button
parseButton token =
  case token of
    '[' : rest
      | not (null rest) && last rest == ']' ->
          maybe invalid Right (parse (init rest))
    _ -> invalid
  where
    invalid = Left ("Invalid button: " ++ show token)

    parse "oct" = Just Oct
    parse "bksp" = Just Backspace
    parse ('*' : a) = Multiply <$> readMaybe a
    parse ('/' : a) = Divide <$> readMaybe a
    parse s =
      case break (== '-') s of
        (a, '-' : '>' : b) -> Replace <$> readMaybe a <*> readMaybe b
        _ -> Append <$> readMaybe s

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      readFile path
        >>= either
          die
          ( pure
              . sum
              . reachable
          )
          . parseButtons
    _ -> die "Invalid path"

  print output

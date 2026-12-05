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

apply :: Button -> Display -> Maybe Display
apply button n
  | result > 9999 || result == n = Nothing
  | otherwise = Just result
  where
    result = calculate button n
    calculate (Append a) x = read (show x ++ show a)
    calculate (Multiply a) x = x * a
    calculate (Divide a) x = x `div` a
    calculate (Replace a b) x = read (replace (show a) (show b) (show x))
    calculate Oct x = read (showOct x "")
    calculate Backspace x = x `div` 10

replace :: String -> String -> String -> String
replace from to = go
  where
    go [] = []
    go s@(c : cs)
      | Just rest <- stripPrefix from s = to ++ go rest
      | otherwise = c : go cs

reachable :: [Button] -> Set.Set Display
reachable buttons = go initial initial
  where
    initial = Set.singleton 0

    go visited frontier
      | Set.null frontier = visited
      | otherwise = go (Set.union visited next) next
      where
        next = Set.difference candidates visited

        candidates =
          Set.fromList
            [ result
            | n <- Set.toList frontier,
              b <- buttons,
              Just result <- [apply b n]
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

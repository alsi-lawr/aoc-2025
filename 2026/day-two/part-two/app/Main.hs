module Main (main) where

import Data.Function ((&))
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Ord (Down (..))
import System.Environment (getArgs)
import System.Exit (die)

-- we start on r every time
colourPositions :: Map.Map Char Int
colourPositions = Map.fromList [('r', 6), ('o', 1), ('y', 2), ('g', 3), ('b', 4), ('v', 5)]

lookupColour :: Char -> IO Int
lookupColour c =
  case Map.lookup c colourPositions of
    Just n -> pure n
    Nothing -> die ("Unknown colour: " ++ show c)

calculateStepDistances :: [Char] -> IO [Int]
calculateStepDistances coloursTraversed = do
  positions <- traverse lookupColour coloursTraversed
  let sorted = sortOn Down positions
  let step prev next =
        let delta = next - (prev `mod` 6)
         in if delta <= 0 then delta + 6 else delta
  sorted
    & zipWith step (6 : sorted)
    & pure

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] -> do
      coloursTraversed <- takeWhile (/= '\n') <$> readFile path
      sum <$> calculateStepDistances coloursTraversed
    _ -> die "Invalid path"

  print output

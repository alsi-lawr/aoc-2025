module Main (main) where

import Control.Monad (foldM)
import Data.Function ((&))
import qualified Data.Map.Strict as Map
import System.Environment (getArgs)
import System.Exit (die)

-- we start on r every time
colourPositions :: Map.Map Char Int
colourPositions = Map.fromList [('r', 6), ('o', 1), ('y', 2), ('g', 3), ('b', 4), ('v', 5)]

lookupColour :: Char -> Either String Int
lookupColour c =
  case Map.lookup c colourPositions of
    Just n -> pure n
    Nothing -> Left ("Unknown colour: " ++ show c)

calculateTotalDistance :: [Char] -> Either String Int
calculateTotalDistance coloursTraversed =
  let positions = map lookupColour coloursTraversed
      step prev next =
        let delta = next - (prev `mod` 6)
         in if delta <= 0 then delta + 6 else delta
      add total result = do
        distance <- result
        pure $! total + distance
   in positions
        & zipWith (liftA2 step) (Right 6 : positions)
        & foldM add 0

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] -> do
      coloursTraversed <- takeWhile (/= '\n') <$> readFile path
      either die pure (calculateTotalDistance coloursTraversed)
    _ -> die "Invalid path"

  print output

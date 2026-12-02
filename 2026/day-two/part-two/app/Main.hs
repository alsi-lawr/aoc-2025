module Main (main) where

import Control.Monad (foldM)
import Data.Function ((&))
import Data.List (foldl')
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
calculateTotalDistance coloursTraversed = do
  counts <- foldM count Map.empty coloursTraversed
  let positions = concatMap (uncurry (flip replicate)) (Map.toDescList counts)
      step prev next =
        let delta = next - (prev `mod` 6)
         in if delta <= 0 then delta + 6 else delta
  pure $!
    positions
      & zipWith step (6 : positions)
      & foldl' (+) 0
  where
    count counts c = do
      p <- lookupColour c
      pure $! Map.insertWith (+) p 1 counts

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] -> do
      coloursTraversed <- takeWhile (/= '\n') <$> readFile path
      either die pure (calculateTotalDistance coloursTraversed)
    _ -> die "Invalid path"

  print output

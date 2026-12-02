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
calculateTotalDistance = fmap totalDistance . foldM count Map.empty
  where
    totalDistance counts =
      let positions =
            counts
              & Map.toDescList
              & concatMap (uncurry (flip replicate))
       in positions
            & zipWith step (6 : positions)
            & foldl' (+) 0

    step prev next = (next - prev - 1) `mod` 6 + 1

    count counts c = do
      p <- lookupColour c
      pure $! Map.insertWith (+) p 1 counts

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      readFile path
        >>= either die pure
          . calculateTotalDistance
          . takeWhile (/= '\n')
    _ -> die "Invalid path"

  print output

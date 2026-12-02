module Main (main) where

import Control.Monad (foldM)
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
calculateTotalDistance =
  foldM add 0 . distances . map lookupColour
  where
    distances positions =
      zipWith (liftA2 step) (Right 6 : positions) positions

    step prev next = (next - prev - 1) `mod` 6 + 1

    add total result = do
      distance <- result
      pure $! total + distance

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

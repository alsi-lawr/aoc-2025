module Main (main) where

import Data.Array.Unboxed (UArray, bounds, listArray, (!))
import System.Environment (getArgs)
import System.Exit (die)

type ForestMap = UArray (Int, Int) Bool

parseForestMap :: String -> Either String ForestMap
parseForestMap contents = do
  rows <- traverse parseTrees (lines contents)
  let height = length rows
      width = case rows of
        [] -> 0
        row : _ -> length row
  pure $
    listArray
      ((0, 0), (height - 1, width - 1))
      [cell == '#' | row <- rows, cell <- row]
  where
    parseTrees forestLine
      | all (`elem` "#.") forestLine = Right forestLine
      | otherwise =
          Left ("expected forest line, got " ++ show forestLine)

data Coord = Coord
  { x :: Int,
    y :: Int
  }
  deriving (Show, Eq)

searchForest :: ForestMap -> Int
searchForest forestMap =
  length
    [ ()
    | rowIndex <- [0 .. maxY],
      colIndex <- [0 .. maxX],
      isTree colIndex rowIndex,
      dx <- [1 .. min (maxX - colIndex) (maxY - rowIndex)],
      dy <- [0 .. min colIndex (maxY - rowIndex - dx)],
      isTree (colIndex + dx) (rowIndex + dy),
      isTree (colIndex - dy) (rowIndex + dx),
      isTree (colIndex + dx - dy) (rowIndex + dx + dy)
    ]
  where
    ((_, _), (maxY, maxX)) = bounds forestMap
    isTree col row = forestMap ! (row, col)

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      readFile path
        >>= either die pure
          . fmap searchForest
          . parseForestMap
    _ -> die "Invalid path"

  print output

module Main (main) where

import Data.Function ((&))
import System.Environment (getArgs)
import System.Exit (die)

parseForestMap :: String -> Either String ForestMap
parseForestMap contents =
  traverse parseTrees (lines contents)
  where
    parseTrees forestLine
      | all (`elem` "#.") forestLine =
          forestLine
            & map (== '#')
            & Right
      | otherwise =
          Left ("expected forest line, got " ++ show forestLine)

data Coord = Coord
  { x :: Int,
    y :: Int
  }
  deriving (Show, Eq)

type ForestMap = [[Bool]]

searchForest :: ForestMap -> Int
searchForest [] = 0
searchForest forestMap@(firstRow : _) =
  length
    [ ()
    | (rowIndex, row) <- zip [0 ..] forestMap,
      (colIndex, tree) <- zip [0 ..] row,
      tree,
      dx <- [1 .. min (width - colIndex - 1) (height - rowIndex - 1)],
      dy <- [0 .. min colIndex (height - rowIndex - dx - 1)],
      isTree (colIndex + dx) (rowIndex + dy),
      isTree (colIndex - dy) (rowIndex + dx),
      isTree (colIndex + dx - dy) (rowIndex + dx + dy)
    ]
  where
    height = length forestMap
    width = length firstRow
    isTree col row = (forestMap !! row) !! col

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

module Main (main) where

import Data.Array (Array, listArray, (!))
import Data.Bits (popCount, shift, shiftL, shiftR, (.&.), (.|.))
import System.Environment (getArgs)
import System.Exit (die)

parseForestMap :: String -> Either String ForestMap
parseForestMap contents =
  case lines contents of
    [] -> Right (0, [])
    rows@(firstRow : _) ->
      (,) (length firstRow) <$> traverse parseTrees rows
  where
    parseTrees forestLine
      | all (`elem` "#.") forestLine =
          Right (foldr encode 0 forestLine)
      | otherwise =
          Left ("expected forest line, got " ++ show forestLine)
    encode cell bits =
      shiftL bits 1 .|. (if cell == '#' then 1 else 0)

data Coord = Coord
  { x :: Int,
    y :: Int
  }
  deriving (Show, Eq)

type ForestMap = (Int, [Integer])

searchForest :: ForestMap -> Int
searchForest (width, forestMap) =
  sum
    [ popCount $
        (rows ! rowIndex)
          .&. shiftR (rows ! (rowIndex + dy)) dx
          .&. shiftL (rows ! (rowIndex + dx)) dy
          .&. shift (rows ! (rowIndex + dx + dy)) (dy - dx)
    | dx <- [1 .. limit],
      dy <- [0 .. limit - dx],
      rowIndex <- [0 .. height - dx - dy - 1]
    ]
  where
    height = length forestMap
    limit = min width height - 1
    rows :: Array Int Integer
    rows = listArray (0, height - 1) forestMap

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

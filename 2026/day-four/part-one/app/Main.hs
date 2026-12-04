module Main (main) where

import Control.Monad (foldM)
import Data.Function ((&))
import System.Environment (getArgs)
import System.Exit (die)

colours :: [Char]
colours = "roygbv?"

parseBarcodes :: String -> Either String [String]
parseBarcodes contents =
  traverse parseBarcode (lines contents)
  where
    parseBarcode barcode
      | all (`elem` colours) barcode =
          barcode
            & Right
      | otherwise =
          Left ("expected barcode, got " ++ show barcode)

findShortestInstructionForBarcode :: String -> Int
findShortestInstructionForBarcode barcode =
  case candidates of
    instructions : _ -> length instructions
    [] -> 0
  where
    candidates =
      [ instructions
      | n <- [1 .. length barcode],
        Just instructions <- [resolve (take n barcode) (drop n barcode)]
      ]

    resolve instructions remaining =
      foldM merge instructions (chunksOf (length instructions) remaining)

    merge instructions chunk =
      sequence (zipWith match instructions (chunk ++ repeat '?'))

    match '?' b = Just b
    match a '?' = Just a
    match a b
      | a == b = Just a
      | otherwise = Nothing

chunksOf :: Int -> [a] -> [[a]]
chunksOf _ [] = []
chunksOf n xs =
  let (chunk, rest) = splitAt n xs
   in chunk : chunksOf n rest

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
              . map findShortestInstructionForBarcode
          )
          . parseBarcodes
    _ -> die "Invalid path"

  print output

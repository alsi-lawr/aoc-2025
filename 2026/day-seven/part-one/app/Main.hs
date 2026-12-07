{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad (foldM, (>=>))
import Data.Bits (shiftL, (.|.))
import qualified Data.ByteString.Char8 as BS
import Data.Char (ord)
import qualified Data.IntMap.Lazy as Map
import qualified Data.IntSet as Set
import Data.Ratio (Ratio, (%))
import System.Environment (getArgs)
import System.Exit (die)

type Label = Int

type Coord = (Ratio Int, Ratio Int)

shovelLabel :: Label
shovelLabel = 646437036

data Instruction
  = Position Coord
  | Offset Coord Label
  | Midpoint Label Label

type Instructions = Map.IntMap (Either String Instruction)

parseLabel :: BS.ByteString -> Either String Label
parseLabel input
  | BS.null input || BS.length input > 6 = invalid
  | encoded < 0 = invalid
  | otherwise = Right encoded
  where
    invalid = Left ("Invalid label: " ++ BS.unpack input)
    encoded = BS.foldl' encode 0 input

    encode acc c
      | acc >= 0 && c >= 'A' && c <= 'Z' =
          shiftL acc 5 .|. (ord c - ord 'A' + 1)
      | otherwise = -1

parseCoord :: BS.ByteString -> Either String Coord
parseCoord input =
  case BS.readInt input of
    Just (x, remainder)
      | Just (',', rest) <- BS.uncons remainder,
        Just (y, end) <- BS.readInt rest,
        BS.null end ->
          Right (x % 1, y % 1)
    _ -> Left ("Invalid coordinate: " ++ BS.unpack input)

parseLine :: BS.ByteString -> Either String (Label, Either String Instruction)
parseLine line =
  case BS.words line of
    [label, "is", "at", coord] ->
      entry label (Position <$> parseCoord coord)
    [label, "is", coord, "from", origin] ->
      entry label (Offset <$> parseCoord coord <*> parseLabel origin)
    [label, "is", "between", a, "and", b] ->
      entry label (Midpoint <$> parseLabel a <*> parseLabel b)
    _ -> Left ("Invalid instruction: " ++ BS.unpack line)
  where
    entry label instruction =
      (\key -> (key, instruction)) <$> parseLabel label

parseInstructions :: BS.ByteString -> Either String Instructions
parseInstructions =
  foldM insertInstruction Map.empty . BS.lines
  where
    insertInstruction !instructions line = do
      (label, instruction) <- parseLine line
      pure $! Map.insert label instruction instructions

evaluate :: (Label -> Either String Coord) -> Instruction -> Either String Coord
evaluate _ (Position coord) =
  Right coord
evaluate resolve (Offset (dx, dy) origin) = do
  (x, y) <- resolve origin
  pure (x + dx, y + dy)
evaluate resolve (Midpoint a b) = do
  (x1, y1) <- resolve a
  (x2, y2) <- resolve b
  pure ((x1 + x2) / 2, (y1 + y2) / 2)

solve :: Instructions -> Set.IntSet -> Label -> Either String Coord
solve instructions visited label
  | Set.member label visited =
      Left ("Circular dependency: " ++ show label)
  | otherwise =
      case Map.lookup label instructions of
        Nothing -> Left ("Unknown label: " ++ show label)
        Just instruction -> instruction >>= evaluate next
  where
    next = solve instructions (Set.insert label visited)

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      BS.readFile path
        >>= either die pure
          . ( parseInstructions >=> \instructions ->
                solve instructions Set.empty shovelLabel
            )
    _ -> die "Invalid path"
  print output

{-# LANGUAGE BangPatterns #-}

module Main (main) where

import Control.Monad ((>=>))
import Data.Bits (shiftL, (.|.))
import Data.Char (ord)
import qualified Data.IntMap.Lazy as Map
import qualified Data.IntSet as Set
import Data.Ratio (Ratio, (%))
import System.Environment (getArgs)
import System.Exit (die)
import Text.Read (readMaybe)

type Label = Int

shovelLabel :: Label
shovelLabel = 646437036

type Coord = (Ratio Int, Ratio Int)

data Instruction
  = Position Coord
  | Offset Coord Label
  | Midpoint Label Label

type Instructions = Map.IntMap (Either String Instruction)

parseLabel :: String -> Either String Label
parseLabel input = go 0 6 input
  where
    invalid = Left ("Invalid label: " ++ show input)

    go :: Int -> Int -> String -> Either String Label
    go !acc _ []
      | acc /= 0 = Right acc
      | otherwise = invalid
    go !acc !remaining (c : cs)
      | remaining > 0 && c >= 'A' && c <= 'Z' =
          go
            (shiftL acc 5 .|. (ord c - ord 'A' + 1))
            (remaining - 1)
            cs
      | otherwise = invalid

parseCoord :: String -> Either String Coord
parseCoord input =
  case break (== ',') input of
    (x, ',' : y) ->
      (,) <$> parseComponent x <*> parseComponent y
    _ -> invalid
  where
    invalid = Left ("Invalid coordinate: " ++ show input)

    parseComponent ('+' : xs) = parseComponent xs
    parseComponent xs =
      maybe invalid (Right . (% 1)) (readMaybe xs)

parseLine :: String -> Either String (Label, Either String Instruction)
parseLine line =
  case words line of
    [label, "is", "at", coord] ->
      entry label (Position <$> parseCoord coord)
    [label, "is", coord, "from", origin] ->
      entry label (Offset <$> parseCoord coord <*> parseLabel origin)
    [label, "is", "between", a, "and", b] ->
      entry label (Midpoint <$> parseLabel a <*> parseLabel b)
    _ -> Left ("Invalid instruction: " ++ show line)
  where
    entry label instruction =
      (\key -> (key, instruction)) <$> parseLabel label

parseInstructions :: String -> Either String Instructions
parseInstructions =
  fmap Map.fromList . traverse parseLine . lines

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
      readFile path
        >>= either die pure
          . ( parseInstructions >=> \instructions ->
                solve instructions Set.empty shovelLabel
            )
    _ -> die "Invalid path"
  print output

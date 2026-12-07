{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad (foldM)
import Data.Bits (shiftL, (.|.))
import qualified Data.ByteString.Char8 as BS
import Data.Char (ord)
import qualified Data.IntMap.Strict as Map
import System.Environment (getArgs)
import System.Exit (die)

type Label = Int

type Coord = (Rational, Rational)

type Equation = (Map.IntMap Rational, Coord)

type Equations = Map.IntMap Equation

xLabel :: Label
xLabel = 24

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
  case BS.readInteger input of
    Just (x, remainder)
      | Just (',', rest) <- BS.uncons remainder,
        Just (y, end) <- BS.readInteger rest,
        BS.null end ->
          Right (fromInteger x, fromInteger y)
    _ -> Left ("Invalid coordinate: " ++ BS.unpack input)

parseLine :: BS.ByteString -> Either String Equation
parseLine line =
  case BS.words line of
    [label, "is", "at", coord] -> do
      a <- parseLabel label
      position <- parseCoord coord
      pure (coefficients [(a, 1)], position)
    [label, "is", coord, "from", origin] -> do
      a <- parseLabel label
      b <- parseLabel origin
      offset <- parseCoord coord
      pure (coefficients [(a, 1), (b, -1)], offset)
    [label, "is", "between", first, "and", second] -> do
      a <- parseLabel label
      b <- parseLabel first
      c <- parseLabel second
      pure (coefficients [(a, 2), (b, -1), (c, -1)], (0, 0))
    _ -> Left ("Invalid instruction: " ++ BS.unpack line)
  where
    coefficients = Map.filter (/= 0) . Map.fromListWith (+)

reduce :: Equations -> Equation -> Equation
reduce equations equation@(terms, (x, y)) =
  case Map.lookupMin terms of
    Just (label, coefficient)
      | Just (pivot, (px, py)) <- Map.lookup label equations ->
          let factor = coefficient / (pivot Map.! label)
           in reduce
                equations
                ( Map.filter (/= 0)
                    $ Map.unionWith (+) terms
                    $ Map.map (* (-factor)) pivot,
                  (x - factor * px, y - factor * py)
                )
    _ -> equation

insertEquation :: Equations -> Equation -> Either String Equations
insertEquation equations equation =
  case reduce equations equation of
    row@(terms, coord) ->
      case Map.lookupMin terms of
        Just (label, _) ->
          Right (Map.insert label row equations)
        Nothing
          | coord == (0, 0) -> Right equations
          | otherwise -> Left "Inconsistent equations"

parseEquations :: BS.ByteString -> Either String Equations
parseEquations =
  foldM insert Map.empty . BS.lines
  where
    insert equations line =
      parseLine line >>= insertEquation equations

solve :: Equations -> Label -> Either String Coord
solve equations label =
  case reduce equations (Map.singleton label 1, (0, 0)) of
    (terms, (x, y))
      | Map.null terms -> Right (-x, -y)
      | otherwise -> Left "Undetermined position"

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      BS.readFile path
        >>= either die pure
          . (>>= flip solve xLabel)
          . parseEquations
    _ -> die "Invalid path"

  print output

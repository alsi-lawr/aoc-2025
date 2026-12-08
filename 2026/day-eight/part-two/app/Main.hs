{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import qualified Data.ByteString.Char8 as BS
import System.Environment (getArgs)
import System.Exit (die)

type Seed = BS.ByteString

triangular :: Integer -> Integer
triangular n = n * (n + 1) `div` 2

findBlock :: Integer -> Integer
findBlock k = search 0 (k + 1)
  where
    search lo hi
      | hi - lo <= 1 = lo
      | triangular mid <= k = search mid hi
      | otherwise = search lo mid
      where
        mid = (lo + hi) `div` 2

findLetter :: Seed -> Integer -> Char
findLetter seed = resolve
  where
    size = fromIntegral (BS.length seed)

    resolve i
      | i < size = BS.index seed (fromIntegral i)
      | otherwise = resolve (2 * n - offset)
      where
        k = i - size
        n = findBlock k
        offset = k - triangular n

findPassword :: Seed -> Integer -> Integer -> BS.ByteString
findPassword seed start len =
  BS.pack $
    map (findLetter seed) [start' - 1 .. start' + len - 2]
  where
    start' = start + 100000000000000

parseInput :: BS.ByteString -> Either String (Seed, Integer, Integer)
parseInput contents =
  case BS.words contents of
    [ "Seed:",
      seed,
      "Password",
      "start:",
      start,
      "Password",
      "length:",
      len
      ]
        | Just (s, "") <- BS.readInteger start,
          Just (l, "") <- BS.readInteger len,
          BS.length seed >= 2,
          s > 0,
          l >= 0 ->
            Right (seed, s, l)
    _ -> Left "Invalid input"

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      BS.readFile path
        >>= either die (pure . (\(s, p, l) -> findPassword s p l))
          . parseInput
    _ -> die "Invalid path"
  BS.putStrLn output

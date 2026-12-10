-- https://en.wikipedia.org/wiki/Constraint_satisfaction_problem
-- https://en.wikipedia.org/wiki/Local_consistency
-- https://en.wikipedia.org/wiki/Constraint_programming
-- https://mfukar.github.io/2015/12/11/haskell-xvi.html
-- https://blog.nilenso.com/blog/2018/07/11/fast-sudoku-solver-in-haskell-2-a-200x-faster-sol
-- https://hackage-content.haskell.org/package/csp-1.4.0/docs/Control-Monad-CSP.html
-- https://www.cs.tufts.edu/~nr/cs257/archive/richard-bird/sudoku.pdf
-- https://www.cs.ox.ac.uk/publications/books/functional/Chapter05Programs.zip
module Main (main) where

import Board (parseGrid)
import qualified Data.ByteString.Char8 as BS
import qualified Part1
import qualified Part2
import Printing (calculatePrintTime, renderGrid)
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      content <- BS.readFile path
      case parseGrid content of
        Just grid -> do
          let partial = Part1.solve grid

          case Part2.search partial of
            Just solved -> do
              BS.putStr (renderGrid solved)
              print (calculatePrintTime solved)
            Nothing -> die "No valid circuit"
        Nothing -> die "Invalid grid"
    _ -> die "Invalid path"

module Part1 (solve) where

import Board
import Constraints
import Control.Monad.ST (ST)
import Data.Array (assocs, bounds)
import Data.Array.MArray (readArray, thaw, writeArray)
import Data.Array.ST (STArray, runSTArray)
import Data.Ix (inRange)

process ::
  STArray s Coord Tile ->
  (Coord, Coord) ->
  [Coord] ->
  ST s ()
process _ _ [] = pure ()
process grid limits (coord : rest) = do
  tile <- readArray grid coord

  case tile of
    Damaged -> do
      north <- constraintAt grid limits coord North
      south <- constraintAt grid limits coord South
      east <- constraintAt grid limits coord East
      west <- constraintAt grid limits coord West

      let constraint North = north
          constraint South = south
          constraint East = east
          constraint West = west

      case resolveTile constraint Damaged of
        Trace trace -> do
          writeArray grid coord (Trace trace)
          process grid limits (neighbours ++ rest)
        _ -> process grid limits rest
    _ -> process grid limits rest
  where
    neighbours =
      filter
        (inRange limits)
        [move coord d | d <- directions]

solve :: Grid -> Grid
solve grid = runSTArray $ do
  mutableGrid <- thaw grid
  process mutableGrid (bounds grid) damaged
  pure mutableGrid
  where
    damaged = [coord | (coord, Damaged) <- assocs grid]

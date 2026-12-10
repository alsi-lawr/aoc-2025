module Constraints
  ( Constraint (..),
    constraintAt,
    gridConstraint,
    traceCompatible,
    candidateTraces,
    resolveTile,
  )
where

import Board
import Control.Monad.ST (ST)
import Data.Array (bounds, (!))
import Data.Array.MArray (readArray)
import Data.Array.ST (STArray)
import Data.Ix (inRange)

data Constraint
  = Required
  | Forbidden
  | Unconstrained
  deriving (Eq, Show)

constraintFrom :: Direction -> Tile -> Constraint
constraintFrom _ Obstruction = Forbidden
constraintFrom _ Damaged = Unconstrained
constraintFrom direction (Trace trace)
  | connects trace (invertDirection direction) = Required
  | otherwise = Forbidden

constraintAt ::
  STArray s Coord Tile ->
  (Coord, Coord) ->
  Coord ->
  Direction ->
  ST s Constraint
constraintAt grid limits coord direction
  | inRange limits neighbour =
      constraintFrom direction <$> readArray grid neighbour
  | otherwise = pure Forbidden
  where
    neighbour = move coord direction

gridConstraint :: Grid -> Coord -> Direction -> Constraint
gridConstraint grid coord direction
  | inRange (bounds grid) neighbour =
      constraintFrom direction (grid ! neighbour)
  | otherwise = Forbidden
  where
    neighbour = move coord direction

traceCompatible :: (Direction -> Constraint) -> Trace -> Bool
traceCompatible constraint trace =
  all compatible directions
  where
    compatible direction =
      case constraint direction of
        Required -> connects trace direction
        Forbidden -> not (connects trace direction)
        Unconstrained -> True

candidateTraces :: (Direction -> Constraint) -> [Trace]
candidateTraces constraint =
  filter (traceCompatible constraint) [minBound .. maxBound]

resolveTile :: (Direction -> Constraint) -> Tile -> Tile
resolveTile constraint Damaged =
  case candidateTraces constraint of
    [trace] -> Trace trace
    _ -> Damaged
resolveTile _ tile = tile

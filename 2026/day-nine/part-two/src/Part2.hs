module Part2 (search) where

import Board
import Constraints
import Data.Array (assocs, bounds, (!), (//))
import Data.Foldable (asum)
import Data.Ix (inRange)
import Data.List (minimumBy)
import Data.Ord (comparing)
import qualified Data.Set as Set
import Part1 (solve)

traceNeighbours :: Grid -> Coord -> [Coord]
traceNeighbours grid coord =
  case grid ! coord of
    Trace trace ->
      [ neighbour
      | direction <- directions,
        connects trace direction,
        let neighbour = move coord direction,
        inRange (bounds grid) neighbour,
        Trace adjacent <- [grid ! neighbour],
        connects adjacent (invertDirection direction)
      ]
    _ -> []

connectedComponent :: Grid -> Coord -> Set.Set Coord
connectedComponent grid start = visit Set.empty [start]
  where
    visit seen [] = seen
    visit seen (coord : rest)
      | Set.member coord seen = visit seen rest
      | otherwise =
          visit
            (Set.insert coord seen)
            (traceNeighbours grid coord ++ rest)

hasPrematureLoop :: Grid -> Bool
hasPrematureLoop grid = visit Set.empty traceCoords
  where
    totalTiles =
      length [() | (_, tile) <- assocs grid, tile /= Obstruction]

    traceCoords =
      [coord | (coord, Trace _) <- assocs grid]

    visit _ [] = False
    visit seen (coord : rest)
      | Set.member coord seen = visit seen rest
      | closed && Set.size component < totalTiles = True
      | otherwise = visit (Set.union seen component) rest
      where
        component = connectedComponent grid coord

        closed =
          all
            ((== 2) . length . traceNeighbours grid)
            (Set.toList component)

validKnownTraces :: Grid -> Bool
validKnownTraces grid =
  and
    [ traceCompatible (gridConstraint grid coord) trace
    | (coord, Trace trace) <- assocs grid
    ]

damagedCandidates :: Grid -> [(Coord, [Trace])]
damagedCandidates grid =
  [ (coord, candidateTraces (gridConstraint grid coord))
  | (coord, Damaged) <- assocs grid
  ]

search :: Grid -> Maybe Grid
search input
  | not (validKnownTraces grid) = Nothing
  | any (null . snd) candidates = Nothing
  | hasPrematureLoop grid = Nothing
  | null candidates =
      if any isTrace (assocs grid)
        then Just grid
        else Nothing
  | otherwise =
      asum
        [ search (grid // [(coord, Trace trace)])
        | trace <- possibilities
        ]
  where
    grid = solve input

    candidates = damagedCandidates grid

    (coord, possibilities) =
      minimumBy (comparing (length . snd)) candidates

    isTrace (_, Trace _) = True
    isTrace _ = False

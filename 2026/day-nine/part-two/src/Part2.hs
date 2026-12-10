module Part2 (solve) where

import Board
import Constraints
import Data.Array (assocs, (//))
import Data.Foldable (asum)
import Data.Graph (components, graphFromEdges)
import Data.List (minimumBy)
import qualified Data.Map.Strict as Map
import Data.Ord (comparing)
import Data.Tree (flatten)

type Domains = Map.Map Coord [Trace]

solve :: Grid -> Maybe Grid
solve grid = do
  solved <- search initial
  pure (grid // [(p, Trace t) | (p, [t]) <- Map.toList solved])
  where
    initial =
      Map.fromList
        [ (p, candidates p tile)
        | (p, tile) <- assocs grid,
          tile /= Obstruction
        ]

    candidates _ (Trace t) = [t]
    candidates p Damaged = candidateTraces (gridConstraint grid p)
    candidates _ _ = []

search :: Domains -> Maybe Domains
search input = do
  domains <- propagate input
  case filter ((> 1) . length . snd) (Map.toList domains) of
    [] -> Just domains
    unresolved ->
      let (p, ts) = minimumBy (comparing (length . snd)) unresolved
       in asum
            [search (Map.insert p [t] domains) | t <- ts]

propagate :: Domains -> Maybe Domains
propagate domains
  | any null domains = Nothing
  | length (groups possible) /= 1 = Nothing
  | domains == next = Just domains
  | otherwise = propagate next
  where
    next =
      Map.mapWithKey
        (\p -> filter (\t -> all (valid p t) directions))
        domains

    edge test p d q =
      case Map.lookup q domains of
        Nothing -> False
        Just ts ->
          test (`connects` d) (domains Map.! p)
            && test (`connects` invertDirection d) ts

    possible = edge any
    forced = edge all

    groups connected =
      let (graph, node, _) =
            graphFromEdges
              [ ( p,
                  p,
                  [ q
                  | d <- directions,
                    let q = move p d,
                    connected p d q
                  ]
                )
              | p <- Map.keys domains
              ]
       in map
            (map (\v -> let (p, _, _) = node v in p) . flatten)
            (components graph)

    componentMap =
      Map.fromList
        [ (p, (root, length group))
        | group@(root : _) <- groups forced,
          p <- group
        ]

    premature p q =
      let (a, size) = componentMap Map.! p
          (b, _) = componentMap Map.! q
       in a == b && size < Map.size domains

    valid p t d
      | connects t d =
          possible p d q
            && (forced p d q || not (premature p q))
      | otherwise =
          maybe
            True
            (any (\s -> not (connects s (invertDirection d))))
            (Map.lookup q domains)
      where
        q = move p d

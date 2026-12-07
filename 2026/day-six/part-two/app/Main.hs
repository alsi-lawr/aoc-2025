module Main (main) where

import Control.Monad ((>=>))
import Data.List (minimumBy)
import qualified Data.Map.Strict as Map
import Data.Ord (comparing)
import qualified Data.Set as Set
import System.Environment (getArgs)
import System.Exit (die)
import Text.Read (readMaybe)

type Light = Integer

type Coord = (Integer, Integer)

type Grid = Map.Map Light (Set.Set Light)

type Connection = (Light, [Light])

type Distances = Map.Map Light Integer

referenceLights :: [(Light, Coord)]
referenceLights =
  [ (1, (47, 30)),
    (2, (29, 59)),
    (3, (56, 35))
  ]

buildGrid :: [Connection] -> Grid
buildGrid =
  Map.fromListWith Set.union . concatMap bidirectional
  where
    bidirectional (a, bs) =
      (a, Set.fromList bs)
        : [(b, Set.singleton a) | b <- bs]

findCorners :: Grid -> [Light]
findCorners =
  Map.keys . Map.filter ((== 2) . Set.size)

distances :: Grid -> Light -> Distances
distances grid start =
  search 0 (Set.singleton start) Map.empty
  where
    search depth frontier visited
      | Set.null frontier = visited
      | otherwise =
          let visited' =
                Map.union visited $
                  Map.fromSet (const depth) frontier

              next =
                Set.filter (`Map.notMember` visited') $
                  Set.unions
                    [ grid Map.! light
                    | light <- Set.toList frontier
                    ]
           in search (depth + 1) next visited'

locateLights :: Grid -> Either String (Light -> Coord)
locateLights grid =
  case findCorners grid of
    [a, b, c, d] ->
      let fromA = distances grid a

          adjacent =
            minimumBy
              (comparing (fromA Map.!))
              [b, c, d]

          fromB = distances grid adjacent
          side = fromA Map.! adjacent

          locate light =
            let da = fromA Map.! light
                db = fromB Map.! light
                x = (da - db + side) `div` 2
                y = da - x
             in (x, y)
       in Right locate
    _ -> Left "Expected four corners"

add :: Coord -> Coord -> Coord
add (x, y) (a, b) = (x + a, y + b)

subtractCoord :: Coord -> Coord -> Coord
subtractCoord (x, y) (a, b) = (x - a, y - b)

orientations :: [Coord -> Coord]
orientations =
  [ \(x, y) ->
      if swap
        then (sx * y, sy * x)
        else (sx * x, sy * y)
  | swap <- [False, True],
    sx <- [-1, 1],
    sy <- [-1, 1]
  ]

orientGrid :: (Light -> Coord) -> Either String (Light -> Coord)
orientGrid locate =
  case candidates of
    [orient] -> Right (orient . locate)
    _ -> Left "No unique orientation"
  where
    candidates =
      [ orient
      | transform <- orientations,
        let offset =
              subtractCoord (47, 30) (transform (locate 1)),
        let orient = add offset . transform,
        all
          (\(light, position) -> orient (locate light) == position)
          referenceLights
      ]

parseGrid :: String -> Either String Grid
parseGrid = fmap buildGrid . traverse parseConnection . lines

parseConnection :: String -> Either String Connection
parseConnection line =
  case break (== '-') line of
    (a, '-' : bs) ->
      maybe invalid Right $
        (,) <$> readMaybe a <*> readMaybe ("[" ++ bs ++ "]")
    _ -> invalid
  where
    invalid = Left ("Invalid connection: " ++ show line)

main :: IO ()
main = do
  args <- getArgs
  output <- case args of
    [path] ->
      readFile path
        >>= either die (pure . ($ 2026))
          . (parseGrid >=> locateLights >=> orientGrid)
    _ -> die "Invalid path"

  print output

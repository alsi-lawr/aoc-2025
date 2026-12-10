-- https://en.wikipedia.org/wiki/Constraint_satisfaction_problem
-- https://en.wikipedia.org/wiki/Local_consistency
-- https://en.wikipedia.org/wiki/Constraint_programming
-- https://mfukar.github.io/2015/12/11/haskell-xvi.html
-- https://blog.nilenso.com/blog/2018/07/11/fast-sudoku-solver-in-haskell-2-a-200x-faster-sol
-- https://hackage-content.haskell.org/package/csp-1.4.0/docs/Control-Monad-CSP.html
-- https://www.cs.tufts.edu/~nr/cs257/archive/richard-bird/sudoku.pdf
-- https://www.cs.ox.ac.uk/publications/books/functional/Chapter05Programs.zip
module Main (main) where

import Control.Monad.ST (ST)
import Data.Array (Array, assocs, bounds, listArray, (!))
import Data.Array.MArray (readArray, thaw, writeArray)
import Data.Array.ST (STArray, runSTArray)
import qualified Data.ByteString.Char8 as BS
import Data.Ix (inRange)
import System.Environment (getArgs)
import System.Exit (die)

data Direction = North | South | East | West
  deriving (Eq, Show)

invertDirection :: Direction -> Direction
invertDirection North = South
invertDirection South = North
invertDirection East = West
invertDirection West = East

type Coord = (Int, Int)

type Grid = Array Coord Tile

move :: Coord -> Direction -> Coord
move (r, c) North = (r - 1, c)
move (r, c) South = (r + 1, c)
move (r, c) East = (r, c + 1)
move (r, c) West = (r, c - 1)

data Trace
  = Vertical
  | Horizontal
  | SouthEast
  | SouthWest
  | NorthEast
  | NorthWest
  deriving (Eq, Show, Enum, Bounded)

data Tile
  = Obstruction
  | Damaged
  | Trace Trace
  deriving (Eq, Show)

connects :: Trace -> Direction -> Bool
connects trace direction =
  let (a, b) = connections trace
   in direction == a || direction == b

connections :: Trace -> (Direction, Direction)
connections Vertical = (North, South)
connections Horizontal = (East, West)
connections SouthEast = (South, East)
connections SouthWest = (South, West)
connections NorthEast = (North, East)
connections NorthWest = (North, West)

parseTile :: Char -> Maybe Tile
parseTile '#' = Just Obstruction
parseTile '.' = Just Damaged
parseTile '|' = Just (Trace Vertical)
parseTile '-' = Just (Trace Horizontal)
parseTile 'F' = Just (Trace SouthEast)
parseTile '7' = Just (Trace SouthWest)
parseTile 'L' = Just (Trace NorthEast)
parseTile 'J' = Just (Trace NorthWest)
parseTile _ = Nothing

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

parseGrid :: BS.ByteString -> Maybe Grid
parseGrid content = do
  rows <- traverse (BS.foldr parseCell (Just [])) (BS.lines content)
  case rows of
    first : _
      | not (null first),
        all ((== length first) . length) rows ->
          Just $
            listArray
              ((0, 0), (length rows - 1, length first - 1))
              (concat rows)
    _ -> Nothing
  where
    parseCell c acc = (:) <$> parseTile c <*> acc

resolveTile :: (Direction -> Constraint) -> Tile -> Tile
resolveTile constraint Damaged =
  case filter valid [minBound .. maxBound] of
    [trace] -> Trace trace
    _ -> Damaged
  where
    valid trace = all (compatible trace) [North, South, East, West]

    compatible trace direction =
      case constraint direction of
        Required -> connects trace direction
        Forbidden -> not (connects trace direction)
        Unconstrained -> True
resolveTile _ tile = tile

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
        [move coord d | d <- [North, South, East, West]]

solve :: Grid -> Grid
solve grid = runSTArray $ do
  mutableGrid <- thaw grid
  process mutableGrid (bounds grid) damaged
  pure mutableGrid
  where
    damaged = [coord | (coord, Damaged) <- assocs grid]

positionFactor :: Coord -> Integer
positionFactor (row, col) =
  1 + fromIntegral row + 1000 * fromIntegral col

calculatePrintTime :: Grid -> Integer
calculatePrintTime grid =
  sum
    [ positionFactor coord * traceFactor trace
    | (coord, Trace trace) <- assocs grid
    ]
  where
    traceFactor Vertical = 2
    traceFactor Horizontal = 3
    traceFactor SouthEast = 5
    traceFactor SouthWest = 7
    traceFactor NorthEast = 11
    traceFactor NorthWest = 13

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      content <- BS.readFile path
      case parseGrid content of
        Just grid -> do
          let solved = solve grid
          BS.putStr (renderGrid solved)
          print (calculatePrintTime solved)
        Nothing -> die "Invalid grid"
    _ -> die "Invalid path"

renderTile :: Tile -> Char
renderTile Obstruction = '#'
renderTile Damaged = '.'
renderTile (Trace Vertical) = '|'
renderTile (Trace Horizontal) = '-'
renderTile (Trace SouthEast) = 'F'
renderTile (Trace SouthWest) = '7'
renderTile (Trace NorthEast) = 'L'
renderTile (Trace NorthWest) = 'J'

renderGrid :: Grid -> BS.ByteString
renderGrid grid =
  BS.unlines
    [ BS.pack [renderTile (grid ! (r, c)) | c <- [0 .. maxCol]]
    | r <- [0 .. maxRow]
    ]
  where
    (_, (maxRow, maxCol)) = bounds grid

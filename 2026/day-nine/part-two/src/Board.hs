module Board
  ( Direction (..),
    Trace (..),
    Tile (..),
    Coord,
    Grid,
    directions,
    invertDirection,
    move,
    connects,
    connections,
    parseGrid,
  )
where

import Data.Array (Array, bounds, listArray, (!))
import qualified Data.ByteString.Char8 as BS

data Direction = North | South | East | West
  deriving (Eq, Show)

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

type Coord = (Int, Int)

type Grid = Array Coord Tile

directions :: [Direction]
directions = [North, South, East, West]

invertDirection :: Direction -> Direction
invertDirection North = South
invertDirection South = North
invertDirection East = West
invertDirection West = East

move :: Coord -> Direction -> Coord
move (r, c) North = (r - 1, c)
move (r, c) South = (r + 1, c)
move (r, c) East = (r, c + 1)
move (r, c) West = (r, c - 1)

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

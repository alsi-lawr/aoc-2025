module Printing (calculatePrintTime, renderGrid) where

import Board
import Data.Array
  ( assocs,
    bounds,
    (!),
  )
import qualified Data.ByteString.Char8 as BS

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

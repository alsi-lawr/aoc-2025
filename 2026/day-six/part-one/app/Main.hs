module Main (main) where

import Control.Monad ((>=>))
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import System.Environment (getArgs)
import System.Exit (die)
import Text.Read (readMaybe)

type Light = Integer

type Grid = Map.Map Light (Set.Set Light)

type Connection = (Light, [Light])

buildGrid :: [Connection] -> Grid
buildGrid =
  Map.fromListWith Set.union . concatMap bidirectional
  where
    bidirectional (a, bs) =
      (a, Set.fromList bs)
        : [(b, Set.singleton a) | b <- bs]

findBoundary :: Grid -> Set.Set Light
findBoundary =
  Map.keysSet . Map.filter ((< 4) . Set.size)

findCentre :: Grid -> Either String Light
findCentre grid =
  search boundary (Map.keysSet grid Set.\\ boundary)
  where
    boundary = findBoundary grid

    search frontier remaining
      | Set.null frontier = Left "Invalid grid"
      | Set.null remaining =
          case Set.toList frontier of
            [centre] -> Right centre
            _ -> Left "No unique centre"
      | otherwise =
          let next =
                Set.intersection remaining $
                  Set.unions
                    [ grid Map.! light
                    | light <- Set.toList frontier
                    ]
           in search next (remaining Set.\\ next)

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
        >>= either die pure
          . (parseGrid >=> findCentre)
    _ -> die "Invalid path"

  print output

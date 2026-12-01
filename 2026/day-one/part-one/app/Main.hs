-- Elves need the supplies
-- There are 6 more types of things the elves need to find and load on the train before it can depart
-- All crates, tanks, boxes, and bins are labeled with the ID # of the type of thing they contain
-- List of each container's ID number is the input
-- IDs have an unknown mapping to the _thing_ it represents
-- 

module Main (main) where

import System.Environment (getArgs)
import System.Exit (die)
import Data.Function ((&))
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Ord (Down(..))
import Text.Read (readMaybe)

readContainerIds :: FilePath -> IO [Int]
readContainerIds path = do
    contents <- readFile path
    traverse parseInt (lines contents)
    where
        parseInt maybeId = 
            case readMaybe maybeId of
                Just n -> pure n
                Nothing -> die (path ++ ": expected int, got" ++ show maybeId)

groupByCountAsc :: [Int] -> [(Int, Int)]
groupByCountAsc containerIds = 
    containerIds
        & map (\x -> (x, 1))
        & Map.fromListWith (+)
        & Map.toList
        & sortOn (Down . snd)

main :: IO ()
main = do
    args <- getArgs
    output <- case args of
        [path] -> do
            containerIds <- readContainerIds path
            containerIds
                & groupByCountAsc
                & take 3
                & map fst
                & product
                & pure

        _ -> die "Invalid path"

    print output

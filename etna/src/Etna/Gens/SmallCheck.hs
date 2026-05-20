{-# LANGUAGE FlexibleInstances #-}
{-# LANGUAGE MultiParamTypeClasses #-}

module Etna.Gens.SmallCheck where

import qualified Test.SmallCheck.Series as SC

import Etna.Properties
  ( FloorArgs(..)
  , NonDigitString(..)
  , ReadsArgs(..)
  , FromFloatArgs(..)
  )

-- | SmallCheck enumerates depth-bounded values of every component type
-- via the 'Serial' instance. We delegate to those built-in instances
-- rather than constraining the search space by hand.
series_floor_dangerously_small_negative :: Monad m => SC.Series m FloorArgs
series_floor_dangerously_small_negative =
  FloorArgs <$> SC.series <*> SC.series <*> SC.series

-- | Digit-free strings: enumerate over the digit-free alphabet
-- '+-.eE ' so any successful parse exposes the bug. Length is capped
-- so the enumeration stays tractable at SmallCheck's typical depths.
series_parse_empty_digit_string_rejected :: Monad m => SC.Series m NonDigitString
series_parse_empty_digit_string_rejected =
  NonDigitString <$> SC.generate (\d -> stringsOfLength nonDigitChars (min d 4))

-- | Non-empty digit strings on either side of the decimal point. The
-- bug-trigger \"1.0\" lives at depth 1, and the enumeration is
-- bounded so SmallCheck doesn't blow up at higher depths.
series_reads_unambiguous :: Monad m => SC.Series m ReadsArgs
series_reads_unambiguous = do
  i <- SC.generate (\d -> [s | n <- [1 .. min (d + 1) 3],
                               s <- stringsOfExactLength digitChars n])
  f <- SC.generate (\d -> [s | n <- [1 .. min (d + 1) 3],
                               s <- stringsOfExactLength digitChars n])
  pure (ReadsArgs i f)

-- | fromFloatDigits round trip: defer to the built-in Int Serial
-- instance, which yields 0, 1, -1, 2, -2, ... by depth.
series_from_float_digits_round_trip :: Monad m => SC.Series m FromFloatArgs
series_from_float_digits_round_trip =
  FromFloatArgs <$> SC.series

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

-- | All strings of length 0..n over the alphabet (lex order).
stringsOfLength :: [Char] -> Int -> [String]
stringsOfLength alphabet n =
  concatMap (stringsOfExactLength alphabet) [0 .. n]

-- | All strings of exactly length n over the alphabet.
stringsOfExactLength :: [Char] -> Int -> [String]
stringsOfExactLength _        0 = [""]
stringsOfExactLength alphabet n =
  [c : s | c <- alphabet, s <- stringsOfExactLength alphabet (n - 1)]

nonDigitChars :: [Char]
nonDigitChars = "+-.eE "

digitChars :: [Char]
digitChars = "0123456789"

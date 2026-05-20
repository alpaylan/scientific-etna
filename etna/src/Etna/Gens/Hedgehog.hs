module Etna.Gens.Hedgehog where

import           Hedgehog (Gen)
import qualified Hedgehog.Gen   as Gen
import qualified Hedgehog.Range as Range

import Etna.Properties
  ( FloorArgs(..)
  , NonDigitString(..)
  , ReadsArgs(..)
  , FromFloatArgs(..)
  )

-- | Wide coefficient/exponent ranges; the property handles bug-region
-- normalisation internally (coef = abs c + 1, expnt = -(abs e + 400))
-- so any (c, neg, e) exposes the bug whenever neg is True. We bound
-- e away from minBound to avoid abs/negate overflow inside the
-- property body.
gen_floor_dangerously_small_negative :: Gen FloorArgs
gen_floor_dangerously_small_negative = do
  c   <- Gen.integral (Range.linearFrom 0 (-1000000000) 1000000000)
  neg <- Gen.bool
  e   <- Gen.int (Range.linearFrom 0 (-1000000) 1000000)
  pure (FloorArgs c neg e)

-- | Digit-free strings of varying length, including the empty string.
gen_parse_empty_digit_string_rejected :: Gen NonDigitString
gen_parse_empty_digit_string_rejected = do
  s <- Gen.string (Range.linear 0 64) (Gen.element nonDigitChars)
  pure (NonDigitString s)

-- | Non-empty integer and fraction halves, each up to 64 digits.
gen_reads_unambiguous :: Gen ReadsArgs
gen_reads_unambiguous = do
  i <- Gen.string (Range.linear 1 64) (Gen.element digitChars)
  f <- Gen.string (Range.linear 1 64) (Gen.element digitChars)
  pure (ReadsArgs i f)

-- | Int range bounded by Double mantissa precision (|n| <= 2^53), so
-- the property's @fromFloatDigits . fromIntegral == fromInteger@
-- invariant is mathematically valid for every generated input. Bias
-- toward zero so the only bug-triggering value (n == 0) appears
-- regularly.
gen_from_float_digits_round_trip :: Gen FromFloatArgs
gen_from_float_digits_round_trip = do
  let safe = 9007199254740992 :: Int  -- 2^53
  n <- Gen.frequency
         [ (1, pure 0)
         , (9, Gen.int (Range.linearFrom 0 (-safe) safe))
         ]
  pure (FromFloatArgs n)

nonDigitChars :: [Char]
nonDigitChars = "+-.eE "

digitChars :: [Char]
digitChars = "0123456789"

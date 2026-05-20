module Etna.Gens.Falsify where

import           Data.List.NonEmpty (NonEmpty(..))
import qualified Test.Falsify.Generator as F
import qualified Test.Falsify.Range     as FR

import Etna.Properties
  ( FloorArgs(..)
  , NonDigitString(..)
  , ReadsArgs(..)
  , FromFloatArgs(..)
  )

-- | Wide ranges for both coefficient and exponent. The property
-- normalises the inputs into the dangerouslySmall regime, so any
-- (c, neg, e) exposes the bug. Exponent is bounded away from minBound
-- so the @-(abs e + 400)@ inside the property body cannot overflow.
gen_floor_dangerously_small_negative :: F.Gen FloorArgs
gen_floor_dangerously_small_negative = do
  cw  <- F.inRange (FR.withOrigin (-1000000000 :: Int, 1000000000) 0)
  neg <- F.bool True
  e   <- F.inRange (FR.withOrigin (-1000000 :: Int, 1000000) 0)
  pure (FloorArgs (toInteger cw) neg e)

-- | Digit-free strings of arbitrary (small-to-medium) length, including
-- the empty string.
gen_parse_empty_digit_string_rejected :: F.Gen NonDigitString
gen_parse_empty_digit_string_rejected = do
  cs <- F.list (FR.between (0 :: Word, 32 :: Word)) (F.elem nonDigitNE)
  pure (NonDigitString cs)

-- | Non-empty integer/fraction halves up to 32 digits each.
gen_reads_unambiguous :: F.Gen ReadsArgs
gen_reads_unambiguous = do
  i <- F.list (FR.between (1 :: Word, 32 :: Word)) (F.elem digitNE)
  f <- F.list (FR.between (1 :: Word, 32 :: Word)) (F.elem digitNE)
  pure (ReadsArgs i f)

-- | Int range bounded by Double mantissa precision (|n| <= 2^53) so
-- the property's invariant is mathematically valid for every input.
-- We bias toward 0 explicitly so the only bug-triggering value
-- appears within the trial budget; the wide branch keeps the
-- distribution library-faithful.
gen_from_float_digits_round_trip :: F.Gen FromFloatArgs
gen_from_float_digits_round_trip = do
  let safe = 9007199254740992 :: Int  -- 2^53
  n <- F.frequency
         [ (1, pure 0)
         , (9, F.inRange (FR.withOrigin (-safe, safe) 0))
         ]
  pure (FromFloatArgs n)

nonDigitNE :: NonEmpty Char
nonDigitNE = '+' :| ['-', '.', 'e', 'E', ' ']

digitNE :: NonEmpty Char
digitNE = '0' :| ['1', '2', '3', '4', '5', '6', '7', '8', '9']

module Etna.Gens.QuickCheck where

import qualified Test.QuickCheck as QC

import Etna.Properties
  ( FloorArgs(..)
  , NonDigitString(..)
  , ReadsArgs(..)
  , FromFloatArgs(..)
  )

-- | Floor-dangerouslySmall: coefficient drawn from QuickCheck's sized
-- Integer distribution; exponent drawn from a wide-but-bounded range
-- (the property normalises with @-(abs e + 400)@, so e cannot be
-- minBound or abs/negate would overflow). The property handles
-- bug-region normalisation internally, so we don't need to bias
-- toward the bug — any (c, neg, e) with neg=True exposes it.
gen_floor_dangerously_small_negative :: QC.Gen FloorArgs
gen_floor_dangerously_small_negative = do
  c   <- QC.arbitrary :: QC.Gen Integer
  neg <- QC.arbitrary
  e   <- QC.choose (-1000000, 1000000)
  pure (FloorArgs c neg e)

-- | Empty-digit-string parser rejection: any digit-free string
-- (including the empty string) must be rejected by scientificP. The
-- length is sized so we cover the empty string, single-character
-- inputs, and longer pathological prefixes.
gen_parse_empty_digit_string_rejected :: QC.Gen NonDigitString
gen_parse_empty_digit_string_rejected = QC.sized $ \sz -> do
  n <- QC.choose (0, max 0 sz)
  cs <- QC.vectorOf n (QC.elements nonDigitChars)
  pure (NonDigitString cs)

-- | Reads-unambiguous: any well-formed @<digits>.<digits>@ string must
-- have exactly one parse. Both halves are non-empty (size >= 1) and
-- length is sized so we routinely cover short and long inputs.
gen_reads_unambiguous :: QC.Gen ReadsArgs
gen_reads_unambiguous = QC.sized $ \sz -> do
  let cap = max 1 sz
  iLen <- QC.choose (1, cap)
  fLen <- QC.choose (1, cap)
  is <- QC.vectorOf iLen (QC.elements digitChars)
  fs <- QC.vectorOf fLen (QC.elements digitChars)
  pure (ReadsArgs is fs)

-- | fromFloatDigits round trip: any Int with |n| <= 2^53 is exactly
-- representable as a Double, so the property's mathematical invariant
-- holds. We size between Int values that fit in Double mantissa (so
-- the property is library-faithful) and explicitly bias toward 0 so
-- the bug surfaces within a few hundred trials.
gen_from_float_digits_round_trip :: QC.Gen FromFloatArgs
gen_from_float_digits_round_trip = do
  let safe = 9007199254740992 :: Int  -- 2^53
  n <- QC.frequency
         [ (1, pure 0)
         , (9, QC.choose (-safe, safe))
         ]
  pure (FromFloatArgs n)

nonDigitChars :: [Char]
nonDigitChars = "+-.eE "

digitChars :: [Char]
digitChars = "0123456789"

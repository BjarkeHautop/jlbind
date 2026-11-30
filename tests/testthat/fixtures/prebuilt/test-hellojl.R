# The tests of the test client in test-prebuilt.R, which build_binary() runs
# against its pruned library.
test_that("hellojl calls its Julia code", {
  expect_equal(greet("R"), "Hello, R!")
  expect_equal(shift(c(1, 2)), c(1, 2))
  expect_equal(shift(c(1, 2), 1), c(2, 3))
  expect_error(fail("boom"), "boom")
})

test_that("hellojl's library keeps the runtime libraries Julia opens later", {
  # PCRE2 and GMP, which the prune script must keep. Only macOS catches their
  # removal: Linux and Windows CI runners have other copies on the search path.
  expect_equal(count_matches("a", "banana"), 3L)
  expect_equal(big_digits(30L), 33L)
})

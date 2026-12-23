! ISO C interfaces. See README.md for buffer rules and errors.
module ricemath_combinatorics
  use, intrinsic :: iso_c_binding
  implicit none
  private
  integer(c_int32_t), parameter, public :: RM_OK = 0, RM_INVALID_INPUT = 1, RM_LENGTH = 2, &
    RM_OVERFLOW = 3, RM_NULL_POINTER = 4, RM_INTERNAL = 5

  ! Unsigned bits: value = hi * 2**64 + lo.
  type, bind(C), public :: rm_u128
    integer(c_int64_t) :: lo, hi
  end type

  ! Written only on error. Text arrays end with c_null_char.
  type, bind(C), public :: rm_detail
    integer(c_int32_t) :: kind
    character(kind=c_char) :: name(32), reason(96)
  end type

  public :: permutation_rank
  public :: permutation_unrank
  public :: next_permutation
  public :: inverse
  public :: compose
  public :: inversions
  public :: is_even
  public :: cycle_type
  public :: order
  public :: combination_rank
  public :: combination_unrank
  public :: next_combination
  public :: gray_encode
  public :: gray_decode
  public :: set_partition_rank
  public :: set_partition_unrank
  public :: next_set_partition
  public :: next_integer_partition
  public :: least_rotation
  public :: next_necklace
  public :: necklace_count
  public :: bracelet_count
  public :: prufer_encode
  public :: prufer_decode

  interface
    ! The rank of a permutation of `0..p_len`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = permutation_rank(a, na, rank, detail)
    function permutation_rank(p, p_len, out, detail) &
        bind(C, name="rm_combinatorics_permutation_rank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function permutation_rank
    ! The permutation of `0..out_len` with the given rank.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = permutation_unrank(rank, out, na, detail)
    function permutation_unrank(rank, out, out_len, detail) &
        bind(C, name="rm_combinatorics_permutation_unrank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      type(rm_u128), value :: rank
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function permutation_unrank
    ! The next permutation of the items in lexicographic order. `has_next` is 0 at the last one.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = next_permutation(bits, na, flag, detail)
    function next_permutation(items, items_len, has_next, detail) &
        bind(C, name="rm_combinatorics_next_permutation") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_int64_t), intent(inout) :: items(*)
      integer(c_size_t), value :: items_len
      integer(c_int32_t), intent(inout) :: has_next
      type(rm_detail), intent(inout) :: detail
    end function next_permutation
    ! The inverse of a permutation. `out_len` must be at least `p_len`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = inverse(a, na, out, na, detail)
    function inverse(p, p_len, out, out_len, detail) &
        bind(C, name="rm_combinatorics_inverse") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function inverse
    ! The product `out[i] = p[q[i]]`. `out_len` must be at least `p_len`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = compose(a, na, b, nb, out, na, detail)
    function compose(p, p_len, q, q_len, out, out_len, detail) &
        bind(C, name="rm_combinatorics_compose") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      integer(c_size_t), intent(in) :: q(*)
      integer(c_size_t), value :: q_len
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function compose
    ! The number of inversions of a permutation.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = inversions(a, na, word, detail)
    function inversions(p, p_len, out, detail) &
        bind(C, name="rm_combinatorics_inversions") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      integer(c_int64_t), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function inversions
    ! Whether a permutation is even: 1 for even, 0 for odd.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = is_even(a, na, flag, detail)
    function is_even(p, p_len, out, detail) &
        bind(C, name="rm_combinatorics_is_even") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      integer(c_int32_t), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function is_even
    ! The cycle lengths, largest first, in `out`. `count` gets the number of cycles.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = cycle_type(a, na, out, na, count, detail)
    function cycle_type(p, p_len, out, out_len, count, detail) &
        bind(C, name="rm_combinatorics_cycle_type") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      integer(c_size_t), intent(inout) :: count
      type(rm_detail), intent(inout) :: detail
    end function cycle_type
    ! The order of a permutation.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = order(a, na, rank, detail)
    function order(p, p_len, out, detail) &
        bind(C, name="rm_combinatorics_order") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: p(*)
      integer(c_size_t), value :: p_len
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function order
    ! The rank of a k-subset of `0..n`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = combination_rank(n, a, na, rank, detail)
    function combination_rank(n, items, items_len, out, detail) &
        bind(C, name="rm_combinatorics_combination_rank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      integer(c_size_t), intent(in) :: items(*)
      integer(c_size_t), value :: items_len
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function combination_rank
    ! The k-subset of `0..n` with the given rank, with k = `out_len`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = combination_unrank(n, rank, out, na, detail)
    function combination_unrank(n, rank, out, out_len, detail) &
        bind(C, name="rm_combinatorics_combination_unrank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      type(rm_u128), value :: rank
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function combination_unrank
    ! The next k-subset in lexicographic order. `has_next` is 0 at the last one.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = next_combination(n, a, na, flag, detail)
    function next_combination(n, items, items_len, has_next, detail) &
        bind(C, name="rm_combinatorics_next_combination") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      integer(c_size_t), intent(inout) :: items(*)
      integer(c_size_t), value :: items_len
      integer(c_int32_t), intent(inout) :: has_next
      type(rm_detail), intent(inout) :: detail
    end function next_combination
    ! The binary Gray code of a value.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = gray_encode(rank%lo, word, detail)
    function gray_encode(value, out, detail) &
        bind(C, name="rm_combinatorics_gray_encode") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_int64_t), value :: value
      integer(c_int64_t), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function gray_encode
    ! The value of a binary Gray code.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = gray_decode(word, bits(1), detail)
    function gray_decode(code, out, detail) &
        bind(C, name="rm_combinatorics_gray_decode") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_int64_t), value :: code
      integer(c_int64_t), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function gray_decode
    ! The rank of a set partition, given as a restricted growth string of at most 25 items.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = set_partition_rank(a, na, rank, detail)
    function set_partition_rank(growth, growth_len, out, detail) &
        bind(C, name="rm_combinatorics_set_partition_rank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: growth(*)
      integer(c_size_t), value :: growth_len
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function set_partition_rank
    ! The set partition of `out_len` items with the given rank, as a growth string.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = set_partition_unrank(rank, out, na, detail)
    function set_partition_unrank(rank, out, out_len, detail) &
        bind(C, name="rm_combinatorics_set_partition_unrank") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      type(rm_u128), value :: rank
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function set_partition_unrank
    ! The next growth string. `has_next` is 0 at the last one.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = next_set_partition(a, na, flag, detail)
    function next_set_partition(growth, growth_len, has_next, detail) &
        bind(C, name="rm_combinatorics_next_set_partition") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(inout) :: growth(*)
      integer(c_size_t), value :: growth_len
      integer(c_int32_t), intent(inout) :: has_next
      type(rm_detail), intent(inout) :: detail
    end function next_set_partition
    ! The next integer partition. `has_next` is 0 at the last one. `new_len` gets the new number of parts when `has_next` is 1.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = next_integer_partition(a, n, na, new_len, flag, detail)
    function next_integer_partition(parts, parts_len, len, new_len, has_next, detail) &
        bind(C, name="rm_combinatorics_next_integer_partition") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(inout) :: parts(*)
      integer(c_size_t), value :: parts_len
      integer(c_size_t), value :: len
      integer(c_size_t), intent(inout) :: new_len
      integer(c_int32_t), intent(inout) :: has_next
      type(rm_detail), intent(inout) :: detail
    end function next_integer_partition
    ! The start of the least rotation of the items.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = least_rotation(bits, na, count, detail)
    function least_rotation(items, items_len, out, detail) &
        bind(C, name="rm_combinatorics_least_rotation") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_int64_t), intent(in) :: items(*)
      integer(c_size_t), value :: items_len
      integer(c_size_t), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function least_rotation
    ! The next necklace over k symbols. `has_next` is 0 at the last one.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = next_necklace(k, a, na, flag, detail)
    function next_necklace(k, items, items_len, has_next, detail) &
        bind(C, name="rm_combinatorics_next_necklace") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: k
      integer(c_size_t), intent(inout) :: items(*)
      integer(c_size_t), value :: items_len
      integer(c_int32_t), intent(inout) :: has_next
      type(rm_detail), intent(inout) :: detail
    end function next_necklace
    ! The number of necklaces of length n over k symbols.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = necklace_count(n, k, rank, detail)
    function necklace_count(n, k, out, detail) &
        bind(C, name="rm_combinatorics_necklace_count") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      integer(c_size_t), value :: k
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function necklace_count
    ! The number of bracelets of length n over k symbols.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = bracelet_count(n, k, rank, detail)
    function bracelet_count(n, k, out, detail) &
        bind(C, name="rm_combinatorics_bracelet_count") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      integer(c_size_t), value :: k
      type(rm_u128), intent(inout) :: out
      type(rm_detail), intent(inout) :: detail
    end function bracelet_count
    ! The Pruefer code of a tree with n vertices. `edges` has 2 (n - 1) items. `work_len` must be at least n and `out_len` at least n - 2.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = prufer_encode(n, a, na, work, n, out, n-2, detail)
    function prufer_encode(n, edges, edges_len, work, work_len, out, out_len, detail) &
        bind(C, name="rm_combinatorics_prufer_encode") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), value :: n
      integer(c_size_t), intent(in) :: edges(*)
      integer(c_size_t), value :: edges_len
      integer(c_size_t), intent(inout) :: work(*)
      integer(c_size_t), value :: work_len
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function prufer_encode
    ! The edges of the tree of a Pruefer code. The tree has `code_len + 2` vertices. `work_len` must be at least `code_len + 2` and `out_len` at least `2 (code_len + 1)`.
    !> Returns RM_OK or a C error status. On error, detail names the failed rule.
    !> Example from test/replay.f90: status = prufer_decode(out, n-2, work, n, b, 2*(n-1), detail)
    function prufer_decode(code, code_len, work, work_len, out, out_len, detail) &
        bind(C, name="rm_combinatorics_prufer_decode") result(status)
      import :: c_size_t, c_int64_t, c_int32_t, rm_u128, rm_detail
      integer(c_int32_t) :: status
      integer(c_size_t), intent(in) :: code(*)
      integer(c_size_t), value :: code_len
      integer(c_size_t), intent(inout) :: work(*)
      integer(c_size_t), value :: work_len
      integer(c_size_t), intent(inout) :: out(*)
      integer(c_size_t), value :: out_len
      type(rm_detail), intent(inout) :: detail
    end function prufer_decode
  end interface
end module ricemath_combinatorics

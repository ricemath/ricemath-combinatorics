! Given the repository fixtures, when called through Fortran, then results agree.
program replay
  use, intrinsic :: iso_c_binding
  use ricemath_combinatorics
  implicit none
  character(16384) :: line
  character(:), allocatable :: name, args, expected, left, item, rest
  integer :: unit, ios, rows, i
  integer(c_size_t) :: a(256), b(256), out(256), work(256), n, k, na, nb, count, new_len
  integer(c_int64_t) :: bits(256), word
  integer(c_int32_t) :: status, flag
  type(rm_u128) :: rank, want
  type(rm_detail) :: detail

  ! fpm runs test programs from the package directory.
  open(newunit=unit, file='../tests/fixtures/values.tsv', status='old', action='read')
  read(unit, '(A)') line
  read(unit, '(A)') line
  rows = 0
  do
    read(unit, '(A)', iostat=ios) line
    if (ios < 0) exit
    if (ios /= 0) error stop 'fixture read'
    rest = trim(line)
    call take(rest, achar(9), name)
    call take(rest, achar(9), args)
    call take(rest, achar(9), item)
    if (len(item) /= 0) error stop 'unexpected fixture error column'
    call take(rest, achar(9), expected)
    name = trim(name)
    out = -1
    status = RM_INTERNAL
    select case (name)
    case ('permutation_rank', 'set_partition_rank', 'inverse', 'inversions', 'cycle_type', 'order')
      call array(args, a, na)
      select case(name)
      case ('permutation_rank')
        status = permutation_rank(a, na, rank, detail)
        call ok(status)
        call check_rank(rank, expected)
        status = permutation_unrank(rank, out, na, detail)
        call same(out, na, args)
      case ('set_partition_rank')
        status = set_partition_rank(a, na, rank, detail)
        call ok(status)
        call check_rank(rank, expected)
        status = set_partition_unrank(rank, out, na, detail)
        call same(out, na, args)
        ! Adjacent ranks prove the successor against the fixture rank.
        status = next_set_partition(a, na, flag, detail)
        call ok(status)
        if (flag == 1) then
          status = set_partition_rank(a, na, want, detail)
          if (want%lo /= rank%lo + 1 .or. want%hi /= rank%hi) error stop 'growth successor'
        end if
      case ('inverse')
        status = inverse(a, na, out, na, detail)
        call same(out, na, expected)
      case ('inversions')
        status = inversions(a, na, word, detail)
        want = uint128(expected)
        if (word /= want%lo) error stop 'inversions'
        call ok(status)
        status = is_even(a, na, flag, detail)
        if ((flag == 1) .neqv. (.not. btest(word, 0))) error stop 'parity'
      case ('cycle_type')
        status = cycle_type(a, na, out, na, count, detail)
        call same(out, count, expected)
      case ('order')
        status = order(a, na, rank, detail)
        call check_rank(rank, expected)
      end select
    case ('compose')
      rest = args
      call take(rest, ';', left)
      call array(left, a, na)
      call array(rest, b, nb)
      status = compose(a, na, b, nb, out, na, detail)
      call same(out, na, expected)
    case ('combination_rank')
      rest = args
      call take(rest, ';', left)
      read(left, *) n
      call array(rest, a, na)
      status = combination_rank(n, a, na, rank, detail)
      call ok(status)
      call check_rank(rank, expected)
      status = combination_unrank(n, rank, out, na, detail)
      call same(out, na, rest)
      status = next_combination(n, a, na, flag, detail)
      call ok(status)
      if (flag == 1) then
        status = combination_rank(n, a, na, want, detail)
        if (want%lo /= rank%lo + 1 .or. want%hi /= rank%hi) error stop 'subset successor'
      end if
    case ('gray_encode')
      rank = uint128(args)
      status = gray_encode(rank%lo, word, detail)
      want = uint128(expected)
      if (word /= want%lo) error stop 'gray encode'
      call ok(status)
      status = gray_decode(word, bits(1), detail)
      if (bits(1) /= rank%lo) error stop 'gray decode'
    case ('necklace_count', 'bracelet_count')
      rest = args
      call take(rest, ';', left)
      read(left, *) n
      read(rest, *) k
      if (name == 'necklace_count') then
        status = necklace_count(n, k, rank, detail)
      else
        status = bracelet_count(n, k, rank, detail)
      end if
      call check_rank(rank, expected)
    case ('least_rotation')
      call array(args, a, na)
      bits(:na) = int(a(:na), c_int64_t)
      status = least_rotation(bits, na, count, detail)
      read(expected, *) n
      if (count /= n) error stop 'least rotation'
    case ('prufer_encode')
      rest = args
      call take(rest, ';', left)
      read(left, *) n
      call array(rest, a, na)
      status = prufer_encode(n, a, na, work, n, out, n-2, detail)
      call ok(status)
      call same(out, n-2, expected)
      status = prufer_decode(out, n-2, work, n, b, 2*(n-1), detail)
      call ok(status)
      ! Edge order and orientation are not part of the tree representation.
      do i = 1, int(na), 2
        if (.not. edge_present(a(i), a(i+1), b, na)) error stop 'decoded tree'
      end do
    case ('next_permutation', 'integer_partitions', 'necklaces')
      if (name == 'next_permutation') then
        call array(args, a, na)
        bits(:na) = int(a(:na), c_int64_t)
      else if (name == 'integer_partitions') then
        read(args, *) n
        a = 0
        a(1) = n
        na = 1
      else
        rest = args
        call take(rest, ';', left)
        read(left, *) na
        read(rest, *) k
        a = 0
      end if
      rest = expected
      do
        call take(rest, '|', item)
        if (name == 'next_permutation') then
          out(:na) = int(bits(:na), c_size_t)
          call same(out, na, item)
          status = next_permutation(bits, na, flag, detail)
        else if (name == 'integer_partitions') then
          call same(a, na, item)
          status = next_integer_partition(a, n, na, new_len, flag, detail)
          if (flag == 1) na = new_len
        else
          call same(a, na, item)
          status = next_necklace(k, a, na, flag, detail)
        end if
        call ok(status)
        if ((flag == 1) .neqv. (len(rest) > 0)) error stop 'sequence termination'
        if (len(rest) == 0) exit
      end do
    case default
      print *, name
      error stop 'unhandled fixture function'
    end select
    call ok(status)
    rows = rows + 1
  end do
  close(unit)
  call errors()
  call boundaries()
  print '(A,I0,A)', 'Fortran: ', rows, ' fixture rows; all 24 functions and errors passed'
contains
  subroutine ok(code)
    integer(c_int32_t), intent(in) :: code
    if (code /= RM_OK) then
      print *, 'unexpected status: ', name, code
      error stop 'C call failed'
    end if
  end subroutine

  subroutine take(text, delimiter, first)
    character(:), allocatable, intent(inout) :: text
    character, intent(in) :: delimiter
    character(:), allocatable, intent(out) :: first
    integer :: pos
    pos = index(text, delimiter)
    if (pos == 0) then
      first = text
      text = ''
    else
      first = text(:pos-1)
      text = text(pos+1:)
    end if
  end subroutine

  subroutine array(text, values, length)
    character(*), intent(in) :: text
    integer(c_size_t), intent(out) :: values(:), length
    character(:), allocatable :: tail, token
    allocate(character(len(text)) :: tail)
    tail = text
    length = 0
    do while (len(tail) > 0)
      call take(tail, ',', token)
      length = length + 1
      if (length > size(values)) error stop 'test buffer too short'
      read(token, *) values(length)
    end do
  end subroutine

  subroutine same(values, length, text)
    integer(c_size_t), intent(in) :: values(:), length
    character(*), intent(in) :: text
    integer(c_size_t) :: target(256), target_len
    call array(text, target, target_len)
    if (length /= target_len) error stop 'array length'
    if (any(values(:length) /= target(:length))) then
      print *, name, text
      error stop 'array value'
    end if
  end subroutine

  function uint128(text) result(value)
    character(*), intent(in) :: text
    type(rm_u128) :: value
    integer(c_int64_t) :: limb(4), carry, total
    integer :: digit, pos, j
    limb = 0
    do pos = 1, len_trim(text)
      digit = iachar(text(pos:pos)) - iachar('0')
      if (digit < 0 .or. digit > 9) error stop 'decimal digit'
      carry = int(digit, c_int64_t)
      do j = 1, 4
        total = limb(j)*10 + carry
        limb(j) = iand(total, int(z'FFFFFFFF', c_int64_t))
        carry = shiftr(total, 32)
      end do
      if (carry /= 0) error stop 'fixture exceeds u128'
    end do
    value%lo = ior(limb(1), shiftl(limb(2), 32))
    value%hi = ior(limb(3), shiftl(limb(4), 32))
  end function

  subroutine check_rank(value, text)
    type(rm_u128), intent(in) :: value
    character(*), intent(in) :: text
    type(rm_u128) :: target
    target = uint128(text)
    if (value%lo /= target%lo .or. value%hi /= target%hi) then
      print *, name, text
      error stop 'u128 value'
    end if
  end subroutine

  logical function edge_present(u, v, edges, length)
    integer(c_size_t), intent(in) :: u, v, edges(:), length
    integer :: j
    edge_present = .false.
    do j = 1, int(length), 2
      if ((edges(j) == u .and. edges(j+1) == v) .or. &
          (edges(j) == v .and. edges(j+1) == u)) edge_present = .true.
    end do
  end function

  ! Given rejected input, when called, then status and detail report failure.
  subroutine errors()
    integer(c_size_t) :: bad(2), buffer(40), scratch(40), size_out
    integer(c_int32_t) :: code, more
    type(rm_u128) :: value
    type(rm_detail) :: error
    bad = 0
    buffer = 0
    value = rm_u128(0_c_int64_t, 0_c_int64_t)
    code = permutation_rank(bad, 2_c_size_t, value, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = permutation_unrank(value, buffer, 35_c_size_t, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = inverse(bad, 2_c_size_t, buffer, 2_c_size_t, error)
    call rejected(code, RM_INVALID_INPUT, error)
    bad = [0_c_size_t, 1_c_size_t]
    code = compose(bad, 2_c_size_t, bad, 1_c_size_t, buffer, 2_c_size_t, error)
    call rejected(code, RM_LENGTH, error)
    bad = 0
    code = inversions(bad, 2_c_size_t, word, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = is_even(bad, 2_c_size_t, more, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = cycle_type(bad, 2_c_size_t, buffer, 2_c_size_t, size_out, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = order(bad, 2_c_size_t, value, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = combination_rank(2_c_size_t, bad, 2_c_size_t, value, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = combination_unrank(1_c_size_t, value, buffer, 2_c_size_t, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = next_combination(2_c_size_t, bad, 2_c_size_t, more, error)
    call rejected(code, RM_INVALID_INPUT, error)
    bad = 2
    code = set_partition_rank(bad, 2_c_size_t, value, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = set_partition_unrank(value, buffer, 26_c_size_t, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = next_set_partition(bad, 2_c_size_t, more, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = next_integer_partition(buffer, 2_c_size_t, 3_c_size_t, size_out, more, error)
    call rejected(code, RM_LENGTH, error)
    code = next_necklace(0_c_size_t, bad, 2_c_size_t, more, error)
    call rejected(code, RM_INVALID_INPUT, error)
    code = necklace_count(256_c_size_t, 256_c_size_t, value, error)
    call rejected(code, RM_OVERFLOW, error)
    code = bracelet_count(256_c_size_t, 256_c_size_t, value, error)
    call rejected(code, RM_OVERFLOW, error)
    code = prufer_encode(3_c_size_t, bad, 2_c_size_t, scratch, 3_c_size_t, buffer, 1_c_size_t, error)
    call rejected(code, RM_LENGTH, error)
    code = prufer_decode(bad, 2_c_size_t, scratch, 0_c_size_t, buffer, 6_c_size_t, error)
    call rejected(code, RM_LENGTH, error)
  end subroutine

  ! Given boundary sizes, when called, then empty and two-vertex objects work.
  subroutine boundaries()
    integer(c_size_t) :: empty(0), pair(2), scratch(2), result(2)
    integer(c_int64_t) :: empty_bits(0)
    integer(c_size_t) :: index_out
    integer(c_int32_t) :: code, more
    type(rm_u128) :: value
    type(rm_detail) :: error
    value = rm_u128(0_c_int64_t, 0_c_int64_t)
    error%kind = -1
    code = permutation_unrank(value, empty, 0_c_size_t, error)
    call ok(code)
    if (error%kind /= -1) error stop 'success changed error detail'
    code = next_permutation(empty_bits, 0_c_size_t, more, error)
    call ok(code)
    if (more /= 0) error stop 'empty permutation successor'
    code = least_rotation(empty_bits, 0_c_size_t, index_out, error)
    call ok(code)
    if (index_out /= 0) error stop 'empty rotation'
    code = next_set_partition(empty, 0_c_size_t, more, error)
    call ok(code)
    if (more /= 0) error stop 'empty growth successor'
    code = next_combination(0_c_size_t, empty, 0_c_size_t, more, error)
    call ok(code)
    if (more /= 0) error stop 'empty subset successor'
    code = prufer_decode(empty, 0_c_size_t, scratch, 2_c_size_t, pair, 2_c_size_t, error)
    call ok(code)
    code = prufer_encode(2_c_size_t, pair, 2_c_size_t, scratch, 2_c_size_t, empty, 0_c_size_t, error)
    call ok(code)
    result = -1
    code = inverse(pair, 2_c_size_t, result, 1_c_size_t, error)
    call rejected(code, RM_LENGTH, error)
    if (any(result /= -1)) error stop 'error changed output'
  end subroutine

  subroutine rejected(code, expected_code, error)
    integer(c_int32_t), intent(in) :: code, expected_code
    type(rm_detail), intent(in) :: error
    if (code /= expected_code) then
      print *, 'error status', code, expected_code, error%name
      error stop 'rejection status'
    end if
    if (error%kind /= code) error stop 'detail kind'
    if (.not. any(error%name == c_null_char)) error stop 'name termination'
    if (.not. any(error%reason == c_null_char)) error stop 'reason termination'
    if (error%name(1) == c_null_char .or. error%reason(1) == c_null_char) error stop 'empty detail'
  end subroutine
end program

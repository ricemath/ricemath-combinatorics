program rank_example
  use, intrinsic :: iso_c_binding
  use ricemath_combinatorics
  implicit none
  integer(c_size_t) :: p(3) = [2_c_size_t, 0_c_size_t, 1_c_size_t]
  type(rm_u128) :: rank
  type(rm_detail) :: detail
  integer(c_int32_t) :: status

  status = permutation_rank(p, size(p, kind=c_size_t), rank, detail)
  if (status == RM_OK) then
    print '(A,I0)', 'rank = ', rank%lo
  else
    print '(A,I0)', 'error status = ', status
  end if
end program

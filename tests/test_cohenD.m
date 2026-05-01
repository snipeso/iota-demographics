function test_cohenD()
[DIndependent, NIndependent] = cohenD([1; 2; 3; 4], [2; 3; 4; 5], false);
[DPaired, NPaired] = cohenD([2; 4; 6; 8], [1; 2; 3; 4], true);

assert(isfinite(DIndependent))
assert(isequal(size(NIndependent), [2 1]))
assert(isfinite(DPaired))
assert(isequal(NPaired, 4))
assert(DPaired > 0)
end

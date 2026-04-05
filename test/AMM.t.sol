pragma solidity ^0.8.20;

import "../src/AMM.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

interface Vm {
    function prank(address msgSender) external;
}

contract AMMTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    TokenA tokenA;
    TokenB tokenB;
    AMM amm;

    address owner;
    address alice;
    address bob;

    uint256 constant BIG = 1_000_000 ether;

    function setUp() public {
        owner = address(this);
        alice = address(0xA11CE);
        bob = address(0xB0B);

        tokenA = new TokenA(BIG * 10);
        tokenB = new TokenB(BIG * 10);
        amm = new AMM(address(tokenA), address(tokenB));

        tokenA.transfer(alice, BIG);
        tokenB.transfer(alice, BIG);
        tokenA.transfer(bob, BIG);
        tokenB.transfer(bob, BIG);

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);

        vm.prank(alice);
        tokenA.approve(address(amm), type(uint256).max);
        vm.prank(alice);
        tokenB.approve(address(amm), type(uint256).max);

        vm.prank(bob);
        tokenA.approve(address(amm), type(uint256).max);
        vm.prank(bob);
        tokenB.approve(address(amm), type(uint256).max);
    }

    function _addBaseLiquidity() internal {
        amm.addLiquidity(100_000 ether, 100_000 ether);
    }

    function testAddLiquidityFirstProvider() public {
        uint256 lpMinted = amm.addLiquidity(100_000 ether, 100_000 ether);
        assert(lpMinted > 0);
        assert(amm.lpToken().balanceOf(owner) == lpMinted);
    }

    function testAddLiquiditySubsequentProvider() public {
        amm.addLiquidity(100_000 ether, 100_000 ether);

        vm.prank(alice);
        uint256 lpMinted = amm.addLiquidity(10_000 ether, 10_000 ether);
        assert(lpMinted > 0);
        assert(amm.lpToken().balanceOf(alice) == lpMinted);
    }

    function testAddLiquidityRevertsWhenNotProportional() public {
        amm.addLiquidity(100_000 ether, 100_000 ether);

        vm.prank(alice);
        bool reverted;
        try amm.addLiquidity(10_000 ether, 9_000 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testAddLiquidityRevertsForZeroAmounts() public {
        bool reverted;
        try amm.addLiquidity(0, 100_000 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testRemoveLiquidityPartial() public {
        uint256 lp = amm.addLiquidity(100_000 ether, 100_000 ether);
        uint256 removeLp = lp / 2;

        uint256 beforeA = tokenA.balanceOf(owner);
        uint256 beforeB = tokenB.balanceOf(owner);
        amm.removeLiquidity(removeLp);

        assert(tokenA.balanceOf(owner) > beforeA);
        assert(tokenB.balanceOf(owner) > beforeB);
    }

    function testRemoveLiquidityFull() public {
        uint256 lp = amm.addLiquidity(100_000 ether, 100_000 ether);
        amm.removeLiquidity(lp);

        assert(amm.lpToken().balanceOf(owner) == 0);
        (uint256 reserveA, uint256 reserveB) = amm.getReserves();
        assert(reserveA == 0);
        assert(reserveB == 0);
    }

    function testRemoveLiquidityRevertsIfTooMuch() public {
        uint256 lp = amm.addLiquidity(100_000 ether, 100_000 ether);
        bool reverted;
        try amm.removeLiquidity(lp + 1) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testSwapTokenAToTokenB() public {
        _addBaseLiquidity();

        uint256 beforeB = tokenB.balanceOf(alice);
        vm.prank(alice);
        uint256 out = amm.swap(address(tokenA), 1_000 ether, 0);
        uint256 afterB = tokenB.balanceOf(alice);

        assert(out > 0);
        assert(afterB > beforeB);
    }

    function testSwapTokenBToTokenA() public {
        _addBaseLiquidity();

        uint256 beforeA = tokenA.balanceOf(alice);
        vm.prank(alice);
        uint256 out = amm.swap(address(tokenB), 1_000 ether, 0);
        uint256 afterA = tokenA.balanceOf(alice);

        assert(out > 0);
        assert(afterA > beforeA);
    }

    function testSwapRevertsOnSlippage() public {
        _addBaseLiquidity();

        vm.prank(alice);
        bool reverted;
        try amm.swap(address(tokenA), 1_000 ether, 10_000 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testInvariantKNonDecreasingAfterSwap() public {
        _addBaseLiquidity();
        (uint256 reserveA1, uint256 reserveB1) = amm.getReserves();
        uint256 kBefore = reserveA1 * reserveB1;

        vm.prank(alice);
        amm.swap(address(tokenA), 5_000 ether, 0);

        (uint256 reserveA2, uint256 reserveB2) = amm.getReserves();
        uint256 kAfter = reserveA2 * reserveB2;
        assert(kAfter >= kBefore);
    }

    function testLargeSwapHasHighPriceImpact() public {
        _addBaseLiquidity();

        vm.prank(alice);
        uint256 out = amm.swap(address(tokenA), 50_000 ether, 0);
        assert(out < 50_000 ether);
    }

    function testSwapRevertsForZeroAmount() public {
        _addBaseLiquidity();

        vm.prank(alice);
        bool reverted;
        try amm.swap(address(tokenA), 0, 0) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testSwapRevertsForInvalidToken() public {
        _addBaseLiquidity();

        vm.prank(alice);
        bool reverted;
        try amm.swap(address(0x1234), 100 ether, 0) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testGetAmountOutWorks() public {
        uint256 out = amm.getAmountOut(1_000 ether, 100_000 ether, 100_000 ether);
        assert(out > 0);
    }

    function testFuzzSwapFunction(uint96 rawAmount) public {
        _addBaseLiquidity();
        uint256 amountIn = (uint256(rawAmount) % (10_000 ether)) + 1 ether;

        uint256 beforeB = tokenB.balanceOf(alice);
        vm.prank(alice);
        uint256 out = amm.swap(address(tokenA), amountIn, 0);
        uint256 afterB = tokenB.balanceOf(alice);

        assert(out > 0);
        assert(afterB == beforeB + out);
    }
}

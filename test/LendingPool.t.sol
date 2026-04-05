pragma solidity ^0.8.20;

import "../src/LendingPool.sol";
import "../src/TokenA.sol";
import "../src/TokenB.sol";

interface Vm {
    function prank(address msgSender) external;
    function warp(uint256 timestamp) external;
}

contract LendingPoolTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    TokenA collateral;
    TokenB debt;
    LendingPool pool;

    address owner;
    address alice;
    address bob;

    uint256 constant BIG = 1_000_000 ether;

    function setUp() public {
        owner = address(this);
        alice = address(0xA11CE);
        bob = address(0xB0B);

        collateral = new TokenA(BIG * 10);
        debt = new TokenB(BIG * 10);
        pool = new LendingPool(address(collateral), address(debt), 1e18);

        collateral.transfer(alice, BIG);
        debt.transfer(alice, BIG / 2);
        collateral.transfer(bob, BIG);
        debt.transfer(bob, BIG / 2);

        debt.transfer(address(pool), BIG);

        vm.prank(alice);
        collateral.approve(address(pool), type(uint256).max);
        vm.prank(alice);
        debt.approve(address(pool), type(uint256).max);

        vm.prank(bob);
        collateral.approve(address(pool), type(uint256).max);
        vm.prank(bob);
        debt.approve(address(pool), type(uint256).max);
    }

    function _depositAndBorrow(address user, uint256 depAmount, uint256 borrowAmount) internal {
        vm.prank(user);
        pool.deposit(depAmount);
        vm.prank(user);
        pool.borrow(borrowAmount);
    }

    function testDepositTracksCollateral() public {
        vm.prank(alice);
        pool.deposit(100 ether);

        (uint256 deposited,,) = pool.positions(alice);
        assert(deposited == 100 ether);
    }

    function testWithdrawWithoutDebtWorks() public {
        vm.prank(alice);
        pool.deposit(100 ether);

        vm.prank(alice);
        pool.withdraw(40 ether);

        (uint256 deposited,,) = pool.positions(alice);
        assert(deposited == 60 ether);
    }

    function testBorrowWithinLtvWorks() public {
        vm.prank(alice);
        pool.deposit(100 ether);

        vm.prank(alice);
        pool.borrow(75 ether);

        (,uint256 borrowed,) = pool.positions(alice);
        assert(borrowed == 75 ether);
    }

    function testBorrowExceedingLtvReverts() public {
        vm.prank(alice);
        pool.deposit(100 ether);

        vm.prank(alice);
        bool reverted;
        try pool.borrow(76 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testRepayPartial() public {
        _depositAndBorrow(alice, 100 ether, 70 ether);

        vm.prank(alice);
        pool.repay(20 ether);

        (,uint256 borrowed,) = pool.positions(alice);
        assert(borrowed == 50 ether);
    }

    function testRepayFull() public {
        _depositAndBorrow(alice, 100 ether, 70 ether);

        vm.prank(alice);
        pool.repay(type(uint256).max);

        (,uint256 borrowed,) = pool.positions(alice);
        assert(borrowed == 0);
    }

    function testBorrowWithZeroCollateralReverts() public {
        vm.prank(alice);
        bool reverted;
        try pool.borrow(1 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testWithdrawWithOutstandingDebtRevertsWhenHealthFactorTooLow() public {
        _depositAndBorrow(alice, 100 ether, 70 ether);

        vm.prank(alice);
        bool reverted;
        try pool.withdraw(20 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testLiquidationAfterPriceDropWorks() public {
        _depositAndBorrow(alice, 100 ether, 70 ether);

        pool.setCollateralPrice(8e17);
        assert(pool.healthFactor(alice) < 1e18);

        uint256 bobCollateralBefore = collateral.balanceOf(bob);
        vm.prank(bob);
        pool.liquidate(alice, 20 ether);
        uint256 bobCollateralAfter = collateral.balanceOf(bob);

        assert(bobCollateralAfter > bobCollateralBefore);
        (,uint256 borrowed,) = pool.positions(alice);
        assert(borrowed < 70 ether);
    }

    function testInterestAccrualOverTimeWithWarp() public {
        _depositAndBorrow(alice, 100 ether, 50 ether);

        uint256 beforeDebt = pool.borrowedWithInterest(alice);
        vm.warp(block.timestamp + 365 days);
        uint256 afterDebt = pool.borrowedWithInterest(alice);

        assert(afterDebt > beforeDebt);
    }

    function testHealthFactorIsMaxWhenNoDebt() public {
        vm.prank(alice);
        pool.deposit(100 ether);

        assert(pool.healthFactor(alice) == type(uint256).max);
    }
}

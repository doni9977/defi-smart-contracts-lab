pragma solidity ^0.8.20;

import "../src/MyToken.sol";

interface Vm {
    function prank(address msgSender) external;
}

contract MyTokenTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    MyToken token;
    address owner;
    address alice;
    address bob;
    address carol;

    uint256 constant INITIAL_SUPPLY = 1_000_000 ether;

    function setUp() public {
        owner = address(this);
        alice = address(0xA11CE);
        bob = address(0xB0B);
        carol = address(0xCA10);
        token = new MyToken(INITIAL_SUPPLY);
    }

    function testNameAndSymbol() public view {
        assert(keccak256(bytes(token.name())) == keccak256(bytes("MyToken")));
        assert(keccak256(bytes(token.symbol())) == keccak256(bytes("MTK")));
    }

    function testInitialSupplyIsAssignedToDeployer() public view {
        assert(token.balanceOf(owner) == INITIAL_SUPPLY);
        assert(token.totalSupply() == INITIAL_SUPPLY);
    }

    function testOwnerCanMint() public {
        uint256 amount = 1_000 ether;
        token.mint(alice, amount);
        assert(token.balanceOf(alice) == amount);
        assert(token.totalSupply() == INITIAL_SUPPLY + amount);
    }

    function testNonOwnerCannotMint() public {
        vm.prank(alice);
        bool reverted;
        try token.mint(alice, 100) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testTransferMovesTokens() public {
        uint256 amount = 100 ether;
        token.transfer(alice, amount);
        assert(token.balanceOf(alice) == amount);
        assert(token.balanceOf(owner) == INITIAL_SUPPLY - amount);
    }

    function testTransferFailsWithInsufficientBalance() public {
        vm.prank(alice);
        bool reverted;
        try token.transfer(bob, 100 ether) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testTransferToZeroAddressFails() public {
        bool reverted;
        try token.transfer(address(0), 100) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testApproveSetsAllowance() public {
        uint256 amount = 500 ether;
        token.approve(alice, amount);
        assert(token.allowance(owner, alice) == amount);
    }

    function testTransferFromWorksWithAllowance() public {
        uint256 amount = 100 ether;
        token.approve(alice, amount);
        vm.prank(alice);
        token.transferFrom(owner, bob, amount);
        assert(token.balanceOf(bob) == amount);
        assert(token.allowance(owner, alice) == 0);
    }

    function testTransferFromFailsWithoutAllowance() public {
        vm.prank(alice);
        bool reverted;
        try token.transferFrom(owner, bob, 100) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testOwnerCanBurn() public {
        uint256 amount = 100 ether;
        token.burn(owner, amount);
        assert(token.balanceOf(owner) == INITIAL_SUPPLY - amount);
        assert(token.totalSupply() == INITIAL_SUPPLY - amount);
    }

    function testTransferFullBalanceWorks() public {
        token.transfer(alice, INITIAL_SUPPLY);
        assert(token.balanceOf(owner) == 0);
        assert(token.balanceOf(alice) == INITIAL_SUPPLY);
    }

    function testApproveToZeroAddressFails() public {
        bool reverted;
        try token.approve(address(0), 100) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testTransferFromToZeroAddressFails() public {
        uint256 amount = 100;
        token.approve(alice, amount);
        vm.prank(alice);
        bool reverted;
        try token.transferFrom(owner, address(0), amount) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testFuzzTransferRandomValidAmounts(uint256 rawAmount) public {
        uint256 amount = (rawAmount % INITIAL_SUPPLY) + 1;
        uint256 ownerBefore = token.balanceOf(owner);
        token.transfer(alice, amount);
        assert(token.balanceOf(owner) == ownerBefore - amount);
        assert(token.balanceOf(alice) == amount);
    }

    function testFuzzTransferExceedingBalanceAlwaysReverts(uint256 rawAmount) public {
        uint256 amount = INITIAL_SUPPLY + 1 + (rawAmount % (INITIAL_SUPPLY * 10));
        bool reverted;
        try token.transfer(alice, amount) {
            reverted = false;
        } catch {
            reverted = true;
        }
        assert(reverted);
    }

    function testFuzzApproveAndTransferFrom(uint256 rawAmount) public {
        uint256 amount = (rawAmount % INITIAL_SUPPLY) + 1;
        token.approve(alice, amount);
        vm.prank(alice);
        token.transferFrom(owner, bob, amount);
        assert(token.balanceOf(bob) == amount);
        assert(token.allowance(owner, alice) == 0);
    }

    function invariantTotalSupplyNeverChangesAfterTransfers() public {
        uint256 supplyBefore = token.totalSupply();

        token.transfer(alice, 100 ether);
        vm.prank(alice);
        token.transfer(bob, 50 ether);
        vm.prank(bob);
        token.transfer(carol, 25 ether);
        vm.prank(carol);
        token.transfer(owner, 10 ether);

        assert(token.totalSupply() == supplyBefore);
    }

    function invariantNoAddressCanHaveMoreThanTotalSupply() public {
        token.mint(alice, 5_000 ether);
        token.transfer(bob, 1_000 ether);

        uint256 supply = token.totalSupply();
        assert(token.balanceOf(owner) <= supply);
        assert(token.balanceOf(alice) <= supply);
        assert(token.balanceOf(bob) <= supply);
        assert(token.balanceOf(carol) <= supply);
    }
}

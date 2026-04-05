pragma solidity ^0.8.20;

import "./SimpleERC20.sol";

contract TokenB is SimpleERC20 {
    address public owner;

    constructor(uint256 initialSupply) SimpleERC20("TokenB", "TKB") {
        owner = msg.sender;
        _mint(msg.sender, initialSupply);
    }

    function mint(address to, uint256 amount) external {
        require(msg.sender == owner, "not owner");
        _mint(to, amount);
    }
}

pragma solidity ^0.8.20;

import "./SimpleERC20.sol";

contract LPToken is SimpleERC20 {
    address public immutable amm;

    modifier onlyAmm() {
        require(msg.sender == amm, "only amm");
        _;
    }

    constructor() SimpleERC20("LP Token", "LPT") {
        amm = msg.sender;
    }

    function mint(address to, uint256 amount) external onlyAmm {
        _mint(to, amount);
    }

    function burn(address from, uint256 amount) external onlyAmm {
        _burn(from, amount);
    }
}

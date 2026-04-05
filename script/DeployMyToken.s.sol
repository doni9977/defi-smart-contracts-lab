pragma solidity ^0.8.20;

import "../src/MyToken.sol";

contract DeployMyTokenScript {
    function run() external returns (MyToken token) {
        token = new MyToken(1_000_000 ether);
    }
}

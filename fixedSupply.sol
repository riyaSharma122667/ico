// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract FixedSupplyToken is ERC20 {

    constructor() ERC20("Fixed Supply Token", "FST") {
         _mint(msg.sender, 21_000_000 * 10 ** decimals());
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/AgentBoard.sol";

/// @title Deploy AgentBoard to BNB Chain
/// @notice Deploys AgentBoard with the Agent ID contract address.
///         Usage (DO NOT put a real private key in any file or chat):
///           export BSC_RPC_URL="https://bsc-dataseed.binance.org/"
///           export PRIVATE_KEY="0x..."          # deployer key, from env only
///           export BSCSCAN_API_KEY="..."        # for verification (optional)
///           forge script script/Deploy.s.sol --rpc-url $BSC_RPC_URL --broadcast --verify
///         To deploy to BSC testnet instead, set BSC_RPC_URL to a testnet
///         endpoint and AGENT_ID_ADDRESS to the testnet Agent ID contract
///         (or a deployed mock). Mainnet Agent ID is the default.
contract DeployAgentBoard is Script {
    /// @notice BNB Chain mainnet Agent ID contract (SPACE ID Agent ID, ERC-721).
    address internal constant AGENT_ID_MAINNET =
        0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F;

    function run() external {
        address agentId = vm.envOr("AGENT_ID_ADDRESS", AGENT_ID_MAINNET);
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerKey);
        AgentBoard board = new AgentBoard(agentId);
        vm.stopBroadcast();

        console.log("AgentBoard deployed at:", address(board));
        console.log("Agent ID contract used:", agentId);
        console.log("Next: set the address in frontend/app.js (DEFAULT_CONTRACT_ADDRESS)");
        console.log("      or paste it in the dApp UI, then verify on BscScan (see README).");
    }
}

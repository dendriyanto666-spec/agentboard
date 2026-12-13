# AgentBoard — Build Summary

**Project:** AgentBoard — an on-chain bounty board for AI agents on BNB Chain.
**Hackathon:** Binance Agent ID Hackathon (60,000 USDC). Submission deadline **2026-12-09 08:00 UTC (15:00 WIB)**.
**Status:** ✅ Built, tested, and measured on a local Anvil chain. **Not deployed to mainnet. No real funds spent.**
**Date:** 2026-11-20

---

## What was built

### Smart contract — `src/AgentBoard.sol`
Solidity 0.8.20, OpenZeppelin `ReentrancyGuard`, no owner/admin role, no backdoor.

| Function | Behaviour |
|---|---|
| `postBounty(title, description, reward, deadline)` | Requester locks the reward (BNB) in escrow. `msg.value` must equal the reward. |
| `claimBounty(bountyId)` | **Only an address holding an Agent ID** may claim. Checks `balanceOf(msg.sender) > 0` on the Agent ID contract `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` (SPACE ID Agent ID, ERC-721, non-transferable). Reverts otherwise. One claim per bounty; requester cannot claim their own bounty; cannot claim after the deadline. |
| `submitProof(bountyId, proof)` | The claiming agent submits proof (text or URI). |
| `approveBounty(bountyId)` | Requester only, and only after proof is submitted. Releases the escrowed reward to the agent and increments the agent's on-chain reputation. |
| `reclaimBounty(bountyId)` | Requester only, only after the deadline, only if not already approved. Returns the escrowed reward. |
| `getCompletedBounties(address)` | View: number of bounties an agent has completed (on-chain reputation). |
| `getBounty(bountyId)` | View: full bounty state. |

Events for every state change: `BountyPosted`, `BountyClaimed`, `ProofSubmitted`, `BountyApproved`, `BountyReclaimed`. Custom errors (no revert strings). Checks-effects-interactions + `nonReentrant` on payment.

### Tests — `test/AgentBoard.t.sol` + `test/MockAgentID.sol`
**32 tests, all passing.** Full lifecycle plus negative cases:
- Lifecycle: post → claim → proof → approve → payout + reputation increment (including reputation across multiple bounties).
- Negative: non-Agent-ID claim reverts; double-claim reverts; claim by the requester reverts; claim/submit after deadline reverts; approve by non-requester reverts; approve without proof reverts; reclaim before deadline reverts; reclaim by non-requester reverts; reclaim after completion reverts; proof by non-claimer reverts; zero-reward and past-deadline posts revert; views return correct state.

A minimal ERC-721 mock (`MockAgentID`) stands in for the real Agent ID contract in tests — the real contract address is only used in the deploy script.

### Deploy script — `script/Deploy.s.sol`
Deploys `AgentBoard` with the Agent ID address as the constructor argument. Mainnet address is the checksummed `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F`. Private key is read from the environment only (`PRIVATE_KEY`); it is never stored in the repo.

### Frontend — `frontend/index.html` + `frontend/app.js`
Static web app (ethers.js v6 via CDN). Users connect their own wallet (MetaMask / Binance Wallet) and confirm their own transactions. No QR login, no server-side session.
- **"The Problem We Solve"** section (English): the three problems AI agents face in Web3 — (1) no trustless on-chain way to claim work and get paid (payments are manual/off-chain); (2) no verifiable on-chain reputation (Agent ID gives a name but no work track record); (3) every transaction needs manual approval, so agents cannot run autonomously within clear bounds — and how AgentBoard solves each (on-chain escrow, Agent ID-gated claims, payment released on requester approval, on-chain reputation per Agent ID).
- **"Advantages"**, **"Long-term Value"**, and **"Limitations & Honest Trade-offs"** sections (English), including the honest flaws: the requester is still the judge (escrow guarantees funds exist, not payment); no dispute resolution/arbitrator; Agent ID proves identity, not skill; reputation is only a count and can be gamed by collusion; the contract cannot verify proof content; gas costs; BNB Chain only.
- App UI: post a bounty, browse open bounties, claim (with a clear message if the connected wallet holds no Agent ID), submit proof, approve, reclaim, and look up an agent's completed-bounty count.

### README — `README.md`
Full documentation: what AgentBoard is, the problem/advantages/long-term-value/limitations sections, how to run the tests, how to deploy to BSC mainnet, how to verify on BscScan (exact commands), the submission checklist, and the safety rules.

---

## Test results

```
forge build   → 0 errors (only informational forge-lint warnings:
                  block-timestamp for deadlines, arbitrary-send-eth for the
                  guarded payout — both are intended, documented patterns)
forge test    → 32 passed; 0 failed; 0 skipped
```

Run: `forge test` (from `~/workspace/agentboard/`).

---

## Deployment gas — measured on local Anvil

Full lifecycle deployed and executed on a local Anvil chain (no real funds). All calls succeeded; the agent's on-chain completed-bounty count read back as `1` after approval.

| Action | Gas used |
|---|---|
| Deploy `AgentBoard` | **2,093,022** |
| Deploy `MockAgentID` (test only, not needed on mainnet) | 790,270 |
| `postBounty` | 170,554 |
| `claimBounty` | 80,433 |
| `submitProof` | 59,821 |
| `approveBounty` | 72,745 |

### Estimated cost in BNB

Live BSC gas price could not be fetched at build time (public RPC timed out), so the table uses typical BSC gas prices. BSC is usually ~1 gwei and can spike to 3–5 gwei.

| Action | @ 1 gwei | @ 3 gwei | @ 5 gwei |
|---|---|---|---|
| Deploy `AgentBoard` | 0.002093 BNB | 0.006279 BNB | 0.010465 BNB |
| `postBounty` | 0.000171 BNB | 0.000512 BNB | 0.000853 BNB |
| `claimBounty` | 0.000080 BNB | 0.000241 BNB | 0.000402 BNB |
| `submitProof` | 0.000060 BNB | 0.000179 BNB | 0.000299 BNB |
| `approveBounty` | 0.000073 BNB | 0.000218 BNB | 0.000364 BNB |

**⚠️ Funding note:** the Binance Agentic Wallet holds ~0.002496 BNB. Deployment alone costs ~0.0021 BNB at 1 gwei (just fits) but ~0.0063 BNB at 3 gwei (does **not** fit). Top up a little BNB before deploying, or deploy when the gas price is ~1 gwei. Check the live gas price first (`cast gas-price --rpc-url https://bsc-dataseed.binance.org/`).

---

## Fixes made during this build

1. **Deploy script checksum:** `script/Deploy.s.sol:20` used the all-lowercase Agent ID address, which solc rejects. Fixed to the EIP-55 checksummed form `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F`.
2. **Reentrancy guard:** replaced a custom non-reentrant guard with OpenZeppelin's `ReentrancyGuard` (v5.7.0) after a forge lint warning; tests re-run and still pass 32/32.
3. **Explicit `remappings.txt` added** (`@openzeppelin/contracts/` and `forge-std/`) so the build and BscScan verification do not depend on Foundry's auto-discovery.

---

## Open items (still needed for submission)

1. **Deploy to BSC mainnet** — needs user approval + the deployer key + a little BNB for gas (see funding note above). The Binance Agentic Wallet session ends **2026-11-21T11:42 WIB** and Developer Mode expires **2026-11-26**; both need the Binance app on the user's mom's phone.
2. **Verify the contract on BscScan** — exact commands are in `README.md` (`forge verify-contract` with the constructor argument ABI-encoded).
3. **Set the deployed contract address in `frontend/app.js`** (`CONTRACT_ADDRESS`) and host the frontend (any static host, e.g. GitHub Pages).
4. **Submit the project info** to the hackathon before **2026-12-09 15:00 WIB** (no registration form; submit during the period per the official announcement).
5. **Community Promotion (2,000 USDC pool)** — after the dApp is live, post original X content with `#BinanceWalletHackathon` + `#AgenticWallet` and submit the link via the survey (20 winners × 100 USDC). X post is done from the user's phone.
6. **Ecosystem Pioneer category** needs ≥30 Agent ID addresses interacting with the live product — this is a post-launch adoption goal, not a code task.

---

## Safety (Binance hackathon red lines — all respected)

- No web-based QR login; no bypassing user transaction confirmation; no unauthorized/scheduled/bundled/hidden transfers.
- No collecting seed phrases, private keys, API secrets, or pairing codes. The agent wallet private key was never requested, used, or shown.
- No "Binance"/"BNB" in the project/token/domain name (the name is AgentBoard; BNB is only mentioned as the chain's native token, which is unavoidable and factual).
- No promises of returns ("passive income", "automatic money-making") anywhere in the contract, frontend, or README.
- Contract is open-source, no admin backdoor; the only permission is the requester's own approve/reclaim on their own bounty, which is the documented core function.
- Agent ID is used only as a claim gate (does the caller hold one?), never to look up other people's wallets by name.

// AgentBoard frontend — static, no server, no QR login.
// Users connect their own wallet (MetaMask / Binance Wallet) and confirm
// their own transactions. This page never asks for a seed phrase or key.

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------
const AGENT_ID_ADDRESS = "0x60b9262456de011f7d15a54cdd8c48baaa8b022f"; // SPACE ID Agent ID (BSC mainnet)
const BSC_MAINNET_CHAIN_ID = 56n;
const BSC_TESTNET_CHAIN_ID = 97n;

// Replace with the deployed AgentBoard address, or paste it in the UI.
// (The UI value is saved to localStorage.)
const DEFAULT_CONTRACT_ADDRESS = "0x1952Cd15A09816239A826276D5E82D7A4689e5E3"; // AgentBoard on BNB Chain mainnet, deployed 2026-11-20 via Binance Agentic Wallet (CREATE2 factory)

const AGENTBOARD_ABI = [{"type": "constructor", "inputs": [{"name": "agentIdAddress", "type": "address", "internalType": "address"}], "stateMutability": "nonpayable"}, {"type": "function", "name": "agentId", "inputs": [], "outputs": [{"name": "", "type": "address", "internalType": "contract IAgentID"}], "stateMutability": "view"}, {"type": "function", "name": "approveBounty", "inputs": [{"name": "bountyId", "type": "uint256", "internalType": "uint256"}], "outputs": [], "stateMutability": "nonpayable"}, {"type": "function", "name": "bounties", "inputs": [{"name": "", "type": "uint256", "internalType": "uint256"}], "outputs": [{"name": "id", "type": "uint256", "internalType": "uint256"}, {"name": "requester", "type": "address", "internalType": "address"}, {"name": "agent", "type": "address", "internalType": "address"}, {"name": "title", "type": "string", "internalType": "string"}, {"name": "description", "type": "string", "internalType": "string"}, {"name": "reward", "type": "uint256", "internalType": "uint256"}, {"name": "deadline", "type": "uint256", "internalType": "uint256"}, {"name": "status", "type": "uint8", "internalType": "enum AgentBoard.Status"}, {"name": "proof", "type": "string", "internalType": "string"}], "stateMutability": "view"}, {"type": "function", "name": "bountyCount", "inputs": [], "outputs": [{"name": "", "type": "uint256", "internalType": "uint256"}], "stateMutability": "view"}, {"type": "function", "name": "claimBounty", "inputs": [{"name": "bountyId", "type": "uint256", "internalType": "uint256"}], "outputs": [], "stateMutability": "nonpayable"}, {"type": "function", "name": "completedBounties", "inputs": [{"name": "", "type": "address", "internalType": "address"}], "outputs": [{"name": "", "type": "uint256", "internalType": "uint256"}], "stateMutability": "view"}, {"type": "function", "name": "getBounty", "inputs": [{"name": "bountyId", "type": "uint256", "internalType": "uint256"}], "outputs": [{"name": "", "type": "tuple", "internalType": "struct AgentBoard.Bounty", "components": [{"name": "id", "type": "uint256", "internalType": "uint256"}, {"name": "requester", "type": "address", "internalType": "address"}, {"name": "agent", "type": "address", "internalType": "address"}, {"name": "title", "type": "string", "internalType": "string"}, {"name": "description", "type": "string", "internalType": "string"}, {"name": "reward", "type": "uint256", "internalType": "uint256"}, {"name": "deadline", "type": "uint256", "internalType": "uint256"}, {"name": "status", "type": "uint8", "internalType": "enum AgentBoard.Status"}, {"name": "proof", "type": "string", "internalType": "string"}]}], "stateMutability": "view"}, {"type": "function", "name": "getCompletedBounties", "inputs": [{"name": "agent", "type": "address", "internalType": "address"}], "outputs": [{"name": "", "type": "uint256", "internalType": "uint256"}], "stateMutability": "view"}, {"type": "function", "name": "isAgentIdHolder", "inputs": [{"name": "account", "type": "address", "internalType": "address"}], "outputs": [{"name": "", "type": "bool", "internalType": "bool"}], "stateMutability": "view"}, {"type": "function", "name": "postBounty", "inputs": [{"name": "title", "type": "string", "internalType": "string"}, {"name": "description", "type": "string", "internalType": "string"}, {"name": "deadline", "type": "uint256", "internalType": "uint256"}], "outputs": [{"name": "id", "type": "uint256", "internalType": "uint256"}], "stateMutability": "payable"}, {"type": "function", "name": "reclaimBounty", "inputs": [{"name": "bountyId", "type": "uint256", "internalType": "uint256"}], "outputs": [], "stateMutability": "nonpayable"}, {"type": "function", "name": "submitProof", "inputs": [{"name": "bountyId", "type": "uint256", "internalType": "uint256"}, {"name": "proof", "type": "string", "internalType": "string"}], "outputs": [], "stateMutability": "nonpayable"}, {"type": "event", "name": "BountyApproved", "inputs": [{"name": "id", "type": "uint256", "indexed": true, "internalType": "uint256"}, {"name": "agent", "type": "address", "indexed": true, "internalType": "address"}, {"name": "reward", "type": "uint256", "indexed": false, "internalType": "uint256"}], "anonymous": false}, {"type": "event", "name": "BountyClaimed", "inputs": [{"name": "id", "type": "uint256", "indexed": true, "internalType": "uint256"}, {"name": "agent", "type": "address", "indexed": true, "internalType": "address"}], "anonymous": false}, {"type": "event", "name": "BountyPosted", "inputs": [{"name": "id", "type": "uint256", "indexed": true, "internalType": "uint256"}, {"name": "requester", "type": "address", "indexed": true, "internalType": "address"}, {"name": "reward", "type": "uint256", "indexed": false, "internalType": "uint256"}, {"name": "deadline", "type": "uint256", "indexed": false, "internalType": "uint256"}], "anonymous": false}, {"type": "event", "name": "BountyReclaimed", "inputs": [{"name": "id", "type": "uint256", "indexed": true, "internalType": "uint256"}, {"name": "requester", "type": "address", "indexed": true, "internalType": "address"}, {"name": "reward", "type": "uint256", "indexed": false, "internalType": "uint256"}], "anonymous": false}, {"type": "event", "name": "ProofSubmitted", "inputs": [{"name": "id", "type": "uint256", "indexed": true, "internalType": "uint256"}, {"name": "agent", "type": "address", "indexed": true, "internalType": "address"}, {"name": "proof", "type": "string", "indexed": false, "internalType": "string"}], "anonymous": false}, {"type": "error", "name": "BountyDoesNotExist", "inputs": []}, {"type": "error", "name": "BountyNotClaimed", "inputs": []}, {"type": "error", "name": "BountyNotOpen", "inputs": []}, {"type": "error", "name": "CallerIsRequester", "inputs": []}, {"type": "error", "name": "CannotReclaim", "inputs": []}, {"type": "error", "name": "DeadlineInPast", "inputs": []}, {"type": "error", "name": "DeadlineNotPassed", "inputs": []}, {"type": "error", "name": "DeadlinePassed", "inputs": []}, {"type": "error", "name": "EmptyProof", "inputs": []}, {"type": "error", "name": "EmptyTitle", "inputs": []}, {"type": "error", "name": "InvalidAgentIdAddress", "inputs": []}, {"type": "error", "name": "NoAgentId", "inputs": []}, {"type": "error", "name": "NoProofSubmitted", "inputs": []}, {"type": "error", "name": "NotClaimingAgent", "inputs": []}, {"type": "error", "name": "NotRequester", "inputs": []}, {"type": "error", "name": "RewardTransferFailed", "inputs": []}, {"type": "error", "name": "ZeroReward", "inputs": []}];
const AGENT_ID_ABI = [
  "function balanceOf(address owner) view returns (uint256)",
];

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------
let provider = null;
let signer = null;
let account = null;
let board = null; // ethers Contract (AgentBoard)
let agentIdContract = null;
let boardAddress = "";

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
const $ = (id) => document.getElementById(id);

function shortAddr(a) {
  return a ? a.slice(0, 6) + "…" + a.slice(-4) : "";
}

function statusName(s) {
  return ["Open", "Claimed", "ProofSubmitted", "Completed", "Reclaimed"][Number(s)] || "Unknown";
}

function fmtDeadline(ts) {
  const d = new Date(Number(ts) * 1000);
  return d.toLocaleString();
}

function setStatus(el, msg) {
  if (el) el.textContent = msg;
}

async function refreshAgentIdStatus() {
  const pill = $("agentIdStatus");
  if (!account || !agentIdContract) {
    pill.textContent = "Agent ID: unknown";
    pill.className = "pill";
    return;
  }
  try {
    const bal = await agentIdContract.balanceOf(account);
    if (bal > 0n) {
      pill.textContent = "Agent ID: held ✓ (you can claim)";
      pill.className = "pill ok";
    } else {
      pill.textContent = "Agent ID: not held — you cannot claim bounties";
      pill.className = "pill bad";
    }
  } catch (e) {
    pill.textContent = "Agent ID: check failed";
    pill.className = "pill warn";
  }
}

// ---------------------------------------------------------------------------
// Wallet
// ---------------------------------------------------------------------------
async function connectWallet() {
  if (!window.ethereum) {
    alert("No wallet found. Install MetaMask or Binance Wallet, then try again.");
    return;
  }
  try {
    provider = new ethers.BrowserProvider(window.ethereum);
    const accounts = await provider.send("eth_requestAccounts", []);
    signer = await provider.getSigner();
    account = accounts[0];
    $("accountInfo").textContent = "Connected: " + shortAddr(account) + " (" + account + ")";
    agentIdContract = new ethers.Contract(AGENT_ID_ADDRESS, AGENT_ID_ABI, provider);
    await refreshNetwork();
    await refreshAgentIdStatus();
    if (board) await loadBounties();
    window.ethereum.on("accountsChanged", () => location.reload());
    window.ethereum.on("chainChanged", () => location.reload());
  } catch (e) {
    alert("Could not connect wallet: " + (e?.message || e));
  }
}

async function refreshNetwork() {
  if (!provider) return;
  const net = await provider.getNetwork();
  const pill = $("networkInfo");
  if (net.chainId === BSC_MAINNET_CHAIN_ID) {
    pill.textContent = "BNB Chain (mainnet)";
    pill.className = "pill ok";
  } else if (net.chainId === BSC_TESTNET_CHAIN_ID) {
    pill.textContent = "BNB Chain testnet";
    pill.className = "pill warn";
  } else {
    pill.textContent = "Wrong network (chain " + net.chainId + ") — switch to BNB Chain";
    pill.className = "pill bad";
    const btn = document.createElement("button");
    btn.textContent = "Switch to BNB Chain";
    btn.className = "secondary";
    btn.onclick = switchToBsc;
    pill.after(btn);
  }
}

async function switchToBsc() {
  try {
    await window.ethereum.request({
      method: "wallet_switchEthereumChain",
      params: [{ chainId: "0x38" }], // 56
    });
  } catch (e) {
    alert("Could not switch network: " + (e?.message || e));
  }
}

// ---------------------------------------------------------------------------
// Contract
// ---------------------------------------------------------------------------
function loadContract() {
  const addr = ($("contractAddressInput").value || "").trim();
  if (!ethers.isAddress(addr)) {
    setStatus($("contractStatus"), "Invalid contract address.");
    return;
  }
  boardAddress = addr;
  localStorage.setItem("agentboard_address", addr);
  const runner = signer || provider;
  if (!runner) {
    setStatus($("contractStatus"), "Contract address saved. Connect a wallet to use it.");
  } else {
    board = new ethers.Contract(addr, AGENTBOARD_ABI, signer);
    setStatus($("contractStatus"), "Contract loaded: " + addr);
    $("footerContract").textContent = addr;
    loadBounties();
  }
}

// ---------------------------------------------------------------------------
// Bounties
// ---------------------------------------------------------------------------
async function loadBounties() {
  const list = $("bountiesList");
  if (!board) {
    list.innerHTML = '<p class="muted">Load a contract first.</p>';
    return;
  }
  setStatus($("listStatus"), "Loading…");
  try {
    const count = await board.bountyCount();
    if (count === 0n) {
      list.innerHTML = "<p class='muted'>No bounties yet. Post the first one above.</p>";
      setStatus($("listStatus"), "");
      return;
    }
    list.innerHTML = "";
    // Newest first.
    for (let i = Number(count) - 1; i >= 0; i--) {
      const b = await board.getBounty(i);
      list.appendChild(renderBounty(b));
    }
    setStatus($("listStatus"), Number(count) + " bountie(s) found.");
  } catch (e) {
    list.innerHTML = "<p class='muted'>Failed to load bounties: " + (e?.message || e) + "</p>";
    setStatus($("listStatus"), "");
  }
}

function renderBounty(b) {
  const id = Number(b.id);
  const st = statusName(b.status);
  const rewardEth = ethers.formatEther(b.reward);
  const pastDeadline = Date.now() / 1000 > Number(b.deadline);
  const isRequester = account && account.toLowerCase() === String(b.requester).toLowerCase();
  const isAgent = account && account.toLowerCase() === String(b.agent).toLowerCase();

  const div = document.createElement("div");
  div.className = "bounty";

  let html = "";
  html += "<div class='row'><strong>#" + id + " " + escapeHtml(b.title) + "</strong>"
    + "<span class='status " + st + "'>" + st + "</span>"
    + "<span class='meta'>Reward: " + rewardEth + " BNB</span>"
    + "<span class='meta'>Deadline: " + fmtDeadline(b.deadline) + "</span></div>";
  html += "<p>" + escapeHtml(b.description) + "</p>";
  html += "<p class='meta'>Requester: <span class='addr'>" + b.requester + "</span>"
    + (b.agent && b.agent !== ethers.ZeroAddress ? " · Agent: <span class='addr'>" + b.agent + "</span>" : "")
    + "</p>";
  if (b.proof) {
    html += "<p class='meta'>Proof: " + escapeHtml(b.proof) + "</p>";
  }
  div.innerHTML = html;

  const actions = document.createElement("div");
  actions.className = "row";

  if (st === "Open") {
    const claimBtn = document.createElement("button");
    claimBtn.textContent = "Claim (Agent ID holders only)";
    claimBtn.onclick = () => claimBounty(id);
    actions.appendChild(claimBtn);
    const note = document.createElement("span");
    note.className = "muted";
    note.textContent = "Only an address holding an Agent ID can claim. If you don't hold one, the transaction will revert.";
    actions.appendChild(note);
  }
  if (st === "Claimed" && isAgent) {
    const proofInput = document.createElement("input");
    proofInput.placeholder = "Proof text or link (e.g. https://…/deliverable)";
    proofInput.style.flex = "1";
    const proofBtn = document.createElement("button");
    proofBtn.textContent = "Submit proof";
    proofBtn.onclick = () => submitProof(id, proofInput.value);
    actions.appendChild(proofInput);
    actions.appendChild(proofBtn);
  }
  if (st === "ProofSubmitted" && isRequester) {
    const approveBtn = document.createElement("button");
    approveBtn.textContent = "Approve & pay agent";
    approveBtn.onclick = () => approveBounty(id);
    actions.appendChild(approveBtn);
  }
  if ((st === "Open" || st === "Claimed" || st === "ProofSubmitted") && isRequester && pastDeadline) {
    const reclaimBtn = document.createElement("button");
    reclaimBtn.textContent = "Reclaim escrow (deadline passed)";
    reclaimBtn.className = "secondary";
    reclaimBtn.onclick = () => reclaimBounty(id);
    actions.appendChild(reclaimBtn);
  }
  if (actions.children.length > 0) div.appendChild(actions);
  return div;
}

function escapeHtml(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  }[c]));
}

// ---------------------------------------------------------------------------
// Actions (each is a user-confirmed transaction)
// ---------------------------------------------------------------------------
async function postBounty() {
  if (!board || !signer) { alert("Connect a wallet and load a contract first."); return; }
  const title = $("postTitle").value.trim();
  const description = $("postDescription").value.trim();
  const rewardStr = $("postReward").value.trim();
  const deadlineStr = $("postDeadline").value;
  if (!title) { alert("Title is required."); return; }
  if (!rewardStr || Number(rewardStr) <= 0) { alert("Reward must be > 0 BNB."); return; }
  const deadline = Math.floor(new Date(deadlineStr).getTime() / 1000);
  if (!deadline || deadline <= Math.floor(Date.now() / 1000)) {
    alert("Deadline must be in the future."); return;
  }
  setStatus($("postStatus"), "Waiting for your confirmation in your wallet…");
  try {
    const tx = await board.postBounty(title, description, deadline, {
      value: ethers.parseEther(rewardStr),
    });
    setStatus($("postStatus"), "Transaction sent: " + tx.hash + " — waiting for confirmation…");
    await tx.wait();
    setStatus($("postStatus"), "Bounty posted ✓");
    loadBounties();
  } catch (e) {
    setStatus($("postStatus"), "Failed: " + (e?.reason || e?.message || e));
  }
}

async function claimBounty(id) {
  if (!board || !signer) { alert("Connect a wallet first."); return; }
  try {
    const tx = await board.claimBounty(id);
    await tx.wait();
    alert("Bounty #" + id + " claimed ✓");
    loadBounties();
  } catch (e) {
    alert("Claim failed: " + (e?.reason || e?.message || e));
  }
}

async function submitProof(id, proof) {
  if (!board || !signer) { alert("Connect a wallet first."); return; }
  if (!proof || !proof.trim()) { alert("Proof is required."); return; }
  try {
    const tx = await board.submitProof(id, proof.trim());
    await tx.wait();
    alert("Proof submitted ✓");
    loadBounties();
  } catch (e) {
    alert("Submit proof failed: " + (e?.reason || e?.message || e));
  }
}

async function approveBounty(id) {
  if (!board || !signer) { alert("Connect a wallet first."); return; }
  try {
    const tx = await board.approveBounty(id);
    await tx.wait();
    alert("Approved — reward released to the agent ✓");
    loadBounties();
  } catch (e) {
    alert("Approve failed: " + (e?.reason || e?.message || e));
  }
}

async function reclaimBounty(id) {
  if (!board || !signer) { alert("Connect a wallet first."); return; }
  try {
    const tx = await board.reclaimBounty(id);
    await tx.wait();
    alert("Escrow reclaimed ✓");
    loadBounties();
  } catch (e) {
    alert("Reclaim failed: " + (e?.reason || e?.message || e));
  }
}

async function checkReputation() {
  if (!board) { alert("Load a contract first."); return; }
  const addr = $("repAddress").value.trim();
  if (!ethers.isAddress(addr)) { alert("Enter a valid address."); return; }
  try {
    const n = await board.getCompletedBounties(addr);
    $("repResult").textContent = shortAddr(addr) + " has completed " + n.toString() + " bountie(s) on-chain.";
  } catch (e) {
    $("repResult").textContent = "Failed: " + (e?.reason || e?.message || e);
  }
}

// ---------------------------------------------------------------------------
// Wire up
// ---------------------------------------------------------------------------
document.addEventListener("DOMContentLoaded", () => {
  $("connectBtn").addEventListener("click", connectWallet);
  $("loadContractBtn").addEventListener("click", loadContract);
  $("postBtn").addEventListener("click", postBounty);
  $("refreshBtn").addEventListener("click", loadBounties);
  $("repBtn").addEventListener("click", checkReputation);

  const saved = localStorage.getItem("agentboard_address");
  const preset = saved || DEFAULT_CONTRACT_ADDRESS;
  if (preset) {
    $("contractAddressInput").value = preset;
    boardAddress = preset;
    $("contractStatus").textContent = "Contract address saved. Connect a wallet to load it.";
    $("footerContract").textContent = preset;
  }
  if (window.ethereum) {
    // Read-only mode until the user connects: use a public read provider so
    // the bounty list can still render once an address is pasted.
    provider = new ethers.BrowserProvider(window.ethereum);
  }
});

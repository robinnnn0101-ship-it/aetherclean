// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address) external view returns (uint256);
}

/// @title VexTokenLocker — simple non-custodial token lock on Elysium
/// @notice Deploy once. Users approve then call lock(). After unlockTime, they call withdraw().
contract VexTokenLocker {
    struct Lock {
        address token;
        address owner;
        uint256 amount;
        uint256 unlockTime;
        bool withdrawn;
    }

    Lock[] public locks;
    mapping(address => uint256[]) public locksByOwner;

    event Locked(uint256 indexed id, address indexed owner, address token, uint256 amount, uint256 unlockTime);
    event Withdrawn(uint256 indexed id, address indexed owner, uint256 amount);

    function lock(address token, uint256 amount, uint256 unlockTime) external returns (uint256 id) {
        require(amount > 0, "amount=0");
        require(unlockTime > block.timestamp, "unlock in past");
        require(IERC20(token).transferFrom(msg.sender, address(this), amount), "transfer failed");

        id = locks.length;
        locks.push(Lock({
            token: token,
            owner: msg.sender,
            amount: amount,
            unlockTime: unlockTime,
            withdrawn: false
        }));
        locksByOwner[msg.sender].push(id);

        emit Locked(id, msg.sender, token, amount, unlockTime);
    }

    function withdraw(uint256 id) external {
        Lock storage l = locks[id];
        require(l.owner == msg.sender, "not owner");
        require(!l.withdrawn, "already withdrawn");
        require(block.timestamp >= l.unlockTime, "still locked");

        l.withdrawn = true;
        require(IERC20(l.token).transfer(msg.sender, l.amount), "transfer failed");

        emit Withdrawn(id, msg.sender, l.amount);
    }

    function getLock(uint256 id) external view returns (Lock memory) {
        return locks[id];
    }

    function getLocksByOwner(address owner) external view returns (uint256[] memory) {
        return locksByOwner[owner];
    }

    function lockCount() external view returns (uint256) {
        return locks.length;
    }
}

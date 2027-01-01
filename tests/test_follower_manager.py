"""Tests für den Follower-Manager."""

import re
from unittest.mock import MagicMock

from losungs_bot.follower_manager import FollowerManager


def test_admin_dm_mentions_only_admin(tmp_path):
    """Ein Anzeigename mit @-Erwähnung darf keine DM an Dritte auslösen."""
    client = MagicMock()
    client.account_followers.return_value = [
        {"id": 1, "acct": "neu@example.social", "display_name": "Hallo @opfer@example.org"}
    ]
    client.me.return_value = {"id": 9, "followers_count": 1}
    manager = FollowerManager(
        client, str(tmp_path / "state.json"), notify_account="admin@example.social"
    )
    manager.process_new_followers()

    dms = [
        c.kwargs["status"]
        for c in client.status_post.call_args_list
        if c.kwargs["visibility"] == "direct"
    ]
    assert len(dms) == 1
    assert re.findall(r"(?<!\w)@\w+", dms[0]) == ["@admin"]

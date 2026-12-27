#!/usr/bin/env python3
"""Races two copies of the game against each other without graphics, each on its own private network, so finding each
other, dropped connections and bad Wi-Fi are real. No GPU and no admin rights. The scenarios run side by side: about 45 s.

Usage: tools/test_two_pcs.py [scenario ...]    name one several times to repeat it
Set APP=build/NotWheels/NotWheels to race the built app instead of the project
"""
import json, os, pathlib, shutil, subprocess, sys, tempfile, threading, time

GODOT = os.environ.get("GODOT", os.path.expanduser("~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64"))
PROJECT = pathlib.Path(__file__).resolve().parent.parent
WIFI = "delay 15ms 10ms loss 8%"
PCS = []
APP = os.environ.get("APP")
# The app can't be given a script to run, but it does read settings from a file beside it: so start in a scene that puts the player in charge.
START = """[gd_scene format=3]
[sub_resource type="GDScript" id="1"]
script/source = "extends Node
func _ready() -> void:
	get_tree().set_script(load(\\"%s\\"))
	get_tree().call_deferred(\\"_initialize\\")
"
[node name="Start" type="Node"]
script = SubResource("1")
"""


class PC:
    """A private network with one copy of the game on it at a time."""

    def __init__(self):
        self.net = subprocess.Popen(["unshare", "-n", "sleep", "300"])
        self.lines, self.game = [], None
        PCS.append(self)

    def sh(self, command):
        subprocess.run(["nsenter", "-t", str(self.net.pid), "-n", *command.split()], check=True)

    def play(self, **opts):
        args = [f"{k}={v}" for k, v in opts.items()]
        game = [APP, "--headless"] if APP else [GODOT, "--headless", "--path", str(PROJECT), "-s", "tools/two_pcs_player.gd"]
        self.game = subprocess.Popen(["nsenter", "-t", str(self.net.pid), "-n", *game, "--", *args],
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        threading.Thread(target=self._read, args=(self.game,), daemon=True).start()
        return self

    def _read(self, game):
        for line in game.stdout:
            self.lines.append(line.rstrip())

    def wait_for(self, text, limit=45, after=""):
        end = time.time() + limit
        while time.time() < end:
            lines = list(self.lines)
            for line in lines[lines.index(after) if after else 0:]:
                if text in line:
                    return line
            time.sleep(0.05)
        raise AssertionError(f"never saw '{text}'")

    def wait_past(self, dist):
        end = time.time() + 45
        while time.time() < end:
            if any(line.startswith("> AT") and float(line.split()[2]) > dist for line in self.lines):
                return
            time.sleep(0.05)
        raise AssertionError(f"never got past {dist}")

    def results(self):
        self.game.wait(55)
        time.sleep(0.1)
        return [json.loads(line.split("RESULT ", 1)[1]) for line in self.lines if "RESULT" in line]


def app_with_player(app):
    """A second name for the app in a folder of its own, with the settings beside it that start the test player."""
    app = pathlib.Path(app).resolve()
    folder = pathlib.Path(tempfile.mkdtemp(prefix="test-", dir=app.parent.parent))
    os.link(app, folder / app.name)
    (folder / "start.tscn").write_text(START % (PROJECT / "tools/two_pcs_player.gd"))
    (folder / "override.cfg").write_text(f'[application]\nrun/main_scene="{folder}/start.tscn"\nrun/flush_stdout_on_print=true\n')
    return str(folder / app.name)


def pair(wifi=None):
    a, b = PC(), PC()
    time.sleep(0.3)
    name = f"v{a.net.pid}"
    subprocess.run(["ip", "link", "add", name, "type", "veth", "peer", "name", name + "b"], check=True)
    for pc, end, address in [(a, name, "10.0.0.1/24"), (b, name + "b", "10.0.0.2/24")]:
        subprocess.run(["ip", "link", "set", end, "netns", str(pc.net.pid)], check=True)
        pc.sh(f"ip link set {end} name lan")
        pc.sh(f"ip addr add {address} dev lan")
        pc.sh("ip link set lan up")
        if wifi:
            pc.sh(f"tc qdisc add dev lan root netem {wifi}")
    return a, b


def agree(a, b, races=1):
    """Both PCs saw the same race. Returns how far off each saw the other's car at worst."""
    ra, rb = a.results(), b.results()
    assert len(ra) == races and len(rb) == races, f"finished {len(ra)} and {len(rb)} races, not {races}"
    for x, y in zip(ra, rb):
        assert x["me"] == 0 and y["me"] == 1, "both think they're the same car"
        assert x["times"] == y["times"], f"different times: {x['times']} and {y['times']}"
        assert x["won"] != y["won"], "both or neither won"
        assert x["cat"] == y["cat"], f"the cat crossed at different times: {x['cat']} and {y['cat']}"
        assert x["cat"] or races > 1, "the cat never crossed"   # rematches skip the part of the lap that sets it off
        gap = max(abs(list(z["seen"].values())[-1][4]) for z in (x, y))
        assert gap < 0.2, f"the race clocks ended {gap:.1f} s apart"
        assert x["models"] == y["models"] == [0, 1], f"wrong cars: {x['models']} {y['models']}"
    off = 0
    for mine, other in [(ra[-1], rb[-1]), (rb[-1], ra[-1])]:
        for half, (dist, _, state, *_) in mine["seen"].items():
            if half in other["seen"]:
                _, shown, _, shown_state, *_ = other["seen"][half]
                if state == 0 and shown_state == 0:
                    off = max(off, abs(dist - shown))
    return ra, rb, off


def pause():
    a, b = pair()
    a.play(role="host", pause=60, care=0.6)
    b.play(role="join")
    b.wait_for("SCREEN Opponent has paused")
    b.wait_for("SCREEN count-in")
    _, _, off = agree(a, b)
    assert off < 0.5, f"saw the other car {off:.2f} from its true place"
    return f"a race with a pause, same times on both. Cars shown within {off * 10:.1f} cm of their true place"


def rematch():
    a, b = pair()
    a.play(role="host", races=3, skip=150, care=0.6)
    b.play(role="join", races=3, skip=150)
    agree(a, b, races=3)
    return "a race and two rematches, same times on both"


def bad_wifi():
    a, b = pair(WIFI)
    a.play(role="host")
    b.play(role="join", crash=1)
    ra, _, off = agree(a, b)
    assert ra[0]["blasts"] >= 1, "the host never saw the joiner's car explode"
    assert off < 0.8, f"saw the other car {off:.2f} from its true place"
    assert ra[0]["hop"] < 1.0, f"the other car hopped {ra[0]['hop']:.2f}"
    return f"{WIFI}: same times, crash seen, cars shown within {off * 10:.1f} cm, worst hop {ra[0]['hop'] * 10:.1f} cm"


def cut():
    a, b = pair()
    a.play(role="host")
    b.play(role="join", care=0.7)
    a.wait_past(60)
    b.sh("ip link set lan down")
    paused = [pc.wait_for("SCREEN Opponent is reconnecting") for pc in (a, b)]
    time.sleep(2)
    b.sh("ip link set lan up")
    for pc, stop in zip((a, b), paused):
        back = pc.wait_for("SCREEN count-in", after=stop)
        go = pc.wait_for("SCREEN clear", after=back)
        moved = float(go.split("my car ")[1].split(",")[0]) - float(stop.split("my car ")[1].split(",")[0])
        assert abs(moved) < 0.5, f"moved {moved} while paused"   # it's on its way again by the time it says so
        hop = abs(float(back.split("theirs ")[1]) - float(go.split("theirs ")[1]))
        assert hop < 1.5, f"the other car hopped {hop:.1f} when the race carried on"
    agree(a, b)
    return "both froze while disconnected, counted back in, and finished with the same times"


def quit_and_return(role="join"):
    a, b = pair()
    a.play(role="host")
    b.play(role="join", quit=80)
    b.wait_for("QUIT")
    a.wait_for("SCREEN Opponent is reconnecting")
    b.game.wait(10)
    b.play(role=role)
    back = b.wait_for("REJOINED")
    a.wait_for("SCREEN count-in")
    assert 50 < float(back.split()[-1]) <= 85, back
    agree(a, b)
    return f"quit at 80, came back as '{role}' and {back[2:].lower()}, and the race finished with the same times"


def wrong_button():
    return quit_and_return("host")


def host_quits():
    a, b = pair()
    a.play(role="host", quit=80)
    b.play(role="join")
    a.wait_for("QUIT")
    b.wait_for("SCREEN Opponent is reconnecting")
    a.game.wait(10)
    a.play(role="host")
    a.wait_for("REJOINED")
    agree(a, b)
    return "the host quit, came back, and the race finished with the same times"


def same_button():
    for role, plea in (("host", "SAYS Both PCs chose to host. One of you needs to join"), ("join", "SCREEN Both PCs chose to join. One of you needs to host")):
        a, b = pair()
        for pc in (a, b):
            pc.play(role=role)
        for pc in (a, b):
            pc.wait_for(plea, 15)
        for pc in (a, b):   # only now: the second may not have heard from the first yet
            pc.game.kill()
    return "both told to choose differently"


def main():
    if "--inside" not in sys.argv:   # become root of a private network of our own, not of the PC
        os.execvp("unshare", ["unshare", "-Urn", "--kill-child", sys.executable, __file__, "--inside", *sys.argv[1:]])
    global APP
    if APP:
        APP = app_with_player(APP)
    wanted = [a for a in sys.argv[1:] if a != "--inside"]
    everything = (pause, rematch, bad_wifi, cut, quit_and_return, wrong_button, host_quits, same_button)
    scenarios = [s for name in wanted for s in everything if s.__name__ == name] or everything
    failed = []

    def run(scenario):
        try:
            print(f"ok    {scenario.__name__}: {scenario()}", flush=True)
        except Exception as problem:
            failed.append(scenario.__name__)
            print(f"FAIL  {scenario.__name__}: {problem}", flush=True)

    threads = [threading.Thread(target=run, args=(s,)) for s in scenarios]
    for t in threads:
        t.start()
        time.sleep(0.4)
    for t in threads:
        t.join()
    for pc in PCS:
        if pc.game and pc.game.poll() is None:
            pc.game.kill()
        pc.net.kill()
        odd = [line for line in pc.lines if "ERROR" in line or "TIMEOUT" in line]
        if odd:
            failed.append("errors")
            print("\n".join(sorted(set(odd))[:6]))
        if failed and os.environ.get("VERBOSE"):
            print("\n".join(["-----"] + [line[:200] for line in pc.lines]))
    if APP:
        shutil.rmtree(pathlib.Path(APP).parent)
    print("FAILED" if failed else "All two-PC checks passed")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Races two to four copies of the game against each other without graphics, each on its own private network, so finding
each other, dropped connections and bad Wi-Fi are real. No GPU and no admin rights. The scenarios run side by side.

Usage: tools/test_two_pcs.py [scenario ...]    name one several times to repeat it
"speed" measures a race of four on the graphics card, and "SHOTS=/existing/folder tools/test_two_pcs.py shots" saves stills of one
Set LEVEL=Medium or LEVEL=Low to draw those two on that graphics level instead of this PC's own
Set PLAYERS=2 for stills of a race between that many. Player 2 looks for another car afterwards
Set ROOM=Roof to have those two on another level than the first, by its name in the menu
Set APP=build/NotWheels/NotWheels to race the built app instead of the project
"""
import json, os, pathlib, re, shutil, subprocess, sys, tempfile, threading, time

GODOT = os.environ.get("GODOT", os.path.expanduser("~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64"))
PROJECT = pathlib.Path(__file__).resolve().parent.parent
WIFI = "delay 15ms 10ms loss 8%"
PATIENCE = 2   # every wait for a player is this many times longer than a quiet PC needs. The same in two_pcs_player.gd
SPARE = int(re.search(r"MemAvailable: +(\d+)", open("/proc/meminfo").read())[1]) / 1e6 - 4   # GB, leaving some for everything else
MOST_AT_ONCE = max(5, min(2 * os.cpu_count(), int(SPARE / 0.45)))   # copies of the game, each about 0.4 GB and a quarter of a processor core
PCS = []
APP = os.environ.get("APP")
LEVEL = os.environ.get("LEVEL")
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
        self.net = subprocess.Popen(["unshare", "-n", "sleep", "600"])
        self.lines, self.game = [], None
        PCS.append(self)

    def sh(self, command):
        subprocess.run(["nsenter", "-t", str(self.net.pid), "-n", *command.split()], check=True)

    def play(self, **opts):
        args = [f"{k}={v}" for k, v in opts.items()]
        game = [APP, "--headless"] if APP else [GODOT, "--headless", "--path", str(PROJECT), "-s", "tools/two_pcs_player.gd"]
        if "shots" in opts or "drawn" in opts:
            renderer = ["--rendering-method", "gl_compatibility"] if LEVEL == "Low" else []
            game = ["env", "LIMIT=150", str(PROJECT / "tools/offscreen.sh"), *renderer, "-s", "tools/two_pcs_player.gd"]
            args += [f"--graphics={LEVEL}"] if LEVEL else []
        self.game = subprocess.Popen(["nsenter", "-t", str(self.net.pid), "-n", *game, "--", *args],
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        threading.Thread(target=self._read, args=(self.game,), daemon=True).start()
        return self

    def _read(self, game):
        for line in game.stdout:
            self.lines.append(line.rstrip())

    def wait_for(self, text, limit=45, after=""):
        end = time.time() + limit * PATIENCE
        while time.time() < end:
            lines = list(self.lines)
            for line in lines[lines.index(after) if after else 0:]:
                if text in line:
                    return line
            assert not any("SCRIPT ERROR" in line for line in lines), "script error"
            time.sleep(0.05)
        raise AssertionError(f"never saw '{text}'")

    def wait_past(self, dist):
        end = time.time() + 45 * PATIENCE
        while time.time() < end:
            if any(line.startswith("> AT") and float(line.split()[2]) > dist for line in self.lines):
                return
            time.sleep(0.05)
        raise AssertionError(f"never got past {dist}")

    def results(self):
        self.game.wait(110 * PATIENCE)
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


def network(count, wifi=None):
    """A home network with this many PCs plugged into one switch."""
    pcs = [PC() for _ in range(count)]
    time.sleep(0.3)
    switch = f"s{pcs[0].net.pid}"
    subprocess.run(["ip", "link", "add", switch, "type", "bridge"], check=True)
    subprocess.run(["ip", "link", "set", switch, "up"], check=True)
    for i, pc in enumerate(pcs):
        pc.port = f"v{pc.net.pid}"
        end = pc.port + "b"
        for command in [f"ip link add {pc.port} type veth peer name {end}", f"ip link set {pc.port} master {switch} up", f"ip link set {end} netns {pc.net.pid}"]:
            subprocess.run(command.split(), check=True)
        pc.sh(f"ip link set {end} name lan")
        pc.sh(f"ip addr add 10.0.0.{i + 1}/24 dev lan")
        pc.sh("ip link set lan up")
        if wifi:
            pc.sh(f"tc qdisc add dev lan root netem {wifi}")
    return pcs


def agree(*pcs, races=1):
    """Every PC saw the same race. Returns what each saw, and how far off any of them saw another's car at worst."""
    results = [pc.results() for pc in pcs]
    assert all(len(r) == races for r in results), f"finished {[len(r) for r in results]} races, not {races}"
    for seen in zip(*results):
        same_race(seen)
    off = 0
    for mine in (r[-1] for r in results):
        for other in (r[-1] for r in results):
            for half, (dists, states, _) in mine["seen"].items():
                if other is not mine and dists and other["seen"].get(half, [[]])[0]:
                    shown, shown_states, _ = other["seen"][half]
                    if states[mine["me"]] == shown_states[mine["me"]] == 0:
                        off = max(off, abs(dists[mine["me"]] - shown[mine["me"]]))
    return *results, off


def same_race(seen, models=None):
    """These results, one from each PC, all tell the same story."""
    for what in ("level", "long", "times", "places", "out", "models", "cat", "uses", "slipped", "crashes"):
        told = [x[what] for x in seen]
        assert all(t == told[0] for t in told), f"different {what}: {told}"
    assert len({x["me"] for x in seen}) == len(seen), "two think they're the same car"
    assert seen[0]["models"] == (models or [0] + [1] * (len(seen[0]["models"]) - 1)), f"wrong cars: {seen[0]['models']}"
    assert sum(x["won"] for x in seen) == 1 and all(x["won"] == (x["places"][x["me"]] == 1) for x in seen), "not one winner"
    gap = max(list(x["seen"].values())[-1][2] for x in seen)
    assert gap < 0.2, f"the race clocks ended {gap:.1f} s apart"


def pause():
    a, b = network(2)
    a.play(role="host", pause=60, care=0.6)
    b.play(role="join")
    b.wait_for("SCREEN Opponent has paused")
    b.wait_for("SCREEN count-in")
    _, _, off = agree(a, b)
    assert off < 0.5, f"saw the other car {off:.2f} from its true place"
    return f"a race with a pause, same times on both. Cars shown within {off * 10:.1f} cm of their true place"


def rematch():
    a, b = network(2)
    a.play(role="host", races=3, skip=150, care=0.6)
    b.play(role="join", races=3, skip=150)
    agree(a, b, races=3)
    return "a race and two rematches, same times on both"


def bad_wifi():
    a, b = network(2, WIFI)
    a.play(role="host")
    b.play(role="join", crash=1)
    ra, _, off = agree(a, b)
    assert ra[0]["blasts"] >= 1, "the host never saw the joiner's car explode"
    assert off < 0.8, f"saw the other car {off:.2f} from its true place"
    assert ra[0]["hop"] < 1.0, f"the other car hopped {ra[0]['hop']:.2f}"
    return f"{WIFI}: same times, crash seen, cars shown within {off * 10:.1f} cm, worst hop {ra[0]['hop'] * 10:.1f} cm"


def cut(count=2):
    pcs = network(count)
    a, b = pcs[0], pcs[-1]
    a.play(role="host", players=count)
    for i, pc in enumerate(pcs[1:]):
        pc.play(role="join", players=count, care=0.7 + 0.05 * i)
    a.wait_past(60)
    b.sh("ip link set lan down")
    paused = [pc.wait_for("SCREEN Opponent is reconnecting") for pc in pcs] if count == 2 else [pc.wait_for("reconnecting") for pc in pcs]
    time.sleep(2)
    b.sh("ip link set lan up")
    for pc, stop in zip(pcs, paused):
        back = pc.wait_for("SCREEN count-in", after=stop)
        go = pc.wait_for("SCREEN clear", after=back)
        moved = float(go.split("my car ")[1].split(",")[0]) - float(stop.split("my car ")[1].split(",")[0])
        assert abs(moved) < 0.5, f"moved {moved} while paused"   # it's on its way again by the time it says so
        hop = max(abs(float(x) - float(y)) for x, y in zip(back.split("theirs ")[1].split(), go.split("theirs ")[1].split()))
        assert hop < 1.5, f"another car hopped {hop:.1f} when the race carried on"
    agree(*pcs)
    return f"all {count} froze while one was disconnected, counted back in, and finished with the same times"


def quit_and_return(role="join", **where):
    a, b = network(2)
    a.play(role="host", **where)
    b.play(role="join", quit=80, **where)
    b.wait_for("QUIT")
    a.wait_for("SCREEN Opponent is reconnecting")
    b.game.wait(10 * PATIENCE)
    b.play(role=role, **where)
    back = b.wait_for("REJOINED")
    a.wait_for("SCREEN count-in")
    assert 50 < float(back.split()[3]) <= 90, back   # already on its way again, faster on some levels than others
    ra, _, _ = agree(a, b)
    on_the_right_level(ra, where)
    return f"quit at 80, came back as '{role}' and {back[2:].lower()}, and the race finished with the same times"


def wrong_button():
    return quit_and_return("host")


def host_quits():
    a, b = network(2)
    a.play(role="host", quit=80)
    b.play(role="join")
    a.wait_for("QUIT")
    b.wait_for("SCREEN Opponent is reconnecting")
    a.game.wait(10 * PATIENCE)
    a.play(role="host")
    a.wait_for("REJOINED")
    agree(a, b)
    return "the host quit, came back, and the race finished with the same times"


def same_button():
    for role, plea in (("host", "SAYS Both PCs chose to host. One of you needs to join"), ("join", "SCREEN Both PCs chose to join. One of you needs to host")):
        a, b = network(2)
        for pc in (a, b):
            pc.play(role=role)
        for pc in (a, b):
            pc.wait_for(plea, 15)
        for pc in (a, b):   # only now: the second may not have heard from the first yet
            pc.game.kill()
    return "both told to choose differently"


def join(pcs, count=None, **opts):
    """The first PC hosts and the rest join, one after another so that everyone's lane is known. Options may be a list, one for each PC."""
    for i, pc in enumerate(pcs):
        if i:
            pcs[i - 1].wait_for("SAYS")   # it's on the start line
        pc.play(**{"role": "join" if i else "host", "players": count or len(pcs), "care": 0.9 - 0.05 * i, **{k: v[i] if isinstance(v, list) else v for k, v in opts.items()}})


def three():
    pcs = network(3)
    join(pcs, races=3, skip=150, pause=[0, 160, 0])
    pcs[0].wait_for("SCREEN Player 2 has paused")
    agree(*pcs, races=3)
    return "a race with a pause and two rematches between three, same times and places on all"


def four_on_bad_wifi():
    pcs = network(4, WIFI)
    join(pcs, crash=[0, 1, 0, 1])
    *results, off = agree(*pcs)
    assert results[0][0]["blasts"] >= 2, "the host didn't see both crashed cars explode"
    hop = max(r[0]["hop"] for r in results)
    assert off < 0.8 and hop < 1.0, f"saw another car {off:.2f} from its true place, or hop {hop:.2f}"
    return f"{WIFI}: same times and places on all four, crashes seen, cars shown within {off * 10:.1f} cm, worst hop {hop * 10:.1f} cm"


def one_of_four_cut():
    return cut(4)


def come_back(quitters, count=4):
    """These players of a race quit halfway, and come back in the opposite order."""
    pcs = network(count)
    join(pcs, quit=[80 if i in quitters else 0 for i in range(count)])
    for i in quitters:
        pcs[i].wait_for("QUIT")
        pcs[i].game.wait(10 * PATIENCE)
    stayed = [pc for i, pc in enumerate(pcs) if i not in quitters]
    for pc in stayed:
        pc.wait_for("reconnecting")
    for i in reversed(quitters):
        pcs[i].play(role="join" if i else "host", players=count)
    for i in quitters:
        back = pcs[i].wait_for("REJOINED")
        assert back.endswith(f"Player {i + 1}") and 50 < float(back.split()[3]) <= 85, back
    agree(*pcs)
    return f"Player {' and '.join(str(i + 1) for i in quitters)} of {count} quit, came back in their own place, and all finished with the same times"


def one_of_four_quits():
    return come_back([2])


def two_of_four_quit():
    return come_back([1, 3])


def host_of_four_quits():
    return come_back([0])


def host_gone_for_good():
    pcs = network(4)
    join(pcs, quit=[80, 0, 0, 0], carry=[0, 2, 0, 0], cat=[0, 100, 100, 100])   # the host never sends the cat
    pcs[0].wait_for("QUIT")
    left = pcs[1:]
    *results, _ = agree(*left)
    assert results[0][0]["out"] == [0] and results[0][0]["places"][0] == 4, results[0][0]
    assert len(results[0][0]["cat"]) == 1, "nobody took over the cat from the host"
    return "the host quit for good, the others carried on and took over the cat, and all three finished with the same times and places"


def back_too_late():
    pcs = network(3)
    join(pcs, races=[2, 2, 1], carry=[2, 0, 0], care=0.6, skip=150, full=1, limit=50)
    pcs[0].wait_past(60)
    pcs[2].sh("ip link set lan down")
    pcs[0].wait_for("SCREEN count-in")
    time.sleep(1)
    pcs[2].sh("ip link set lan up")
    pcs[2].wait_for("SAYS A race is under way")
    a, b, c = (pc.results() for pc in pcs)
    assert a[0]["out"] == [2] and len(a) == len(b) == 2 and len(c) == 1, f"{len(a)}, {len(b)} and {len(c)} races"
    same_race([a[0], b[0]])
    same_race([a[1], b[1], c[0]])
    return "one was cut off, the others carried on, and all three raced again once it was back"


def late_arrival(skip=150, **where):
    pcs = network(3)
    join(pcs[:2], races=2, skip=skip, full=1, **where)
    pcs[0].wait_past(60)
    pcs[2].play(role="join", players=3, skip=skip, **where)
    pcs[2].wait_for("SAYS A race is under way")
    a, b, c = (pc.results() for pc in pcs)
    same_race([a[0], b[0]])
    assert len(a[1]["times"]) == 3, "the late player wasn't in the second race"
    same_race([a[1], b[1], c[0]])
    on_the_right_level(a + b + c, where)
    return "a third player arrived during a race between two, waited, and was in the next one"


OTHER = {"levels": 1, "level": "Stand-in"}   # everyone has a second level, a stand-in, and whoever hosts picks it


def on_the_right_level(results, where):
    wanted = where.get("level", "Living Room")
    assert all(r["level"] == wanted for r in results), f"raced on {[r['level'] for r in results]}, not {wanted}"


def other_level():
    return "on the level the host picked: " + quit_and_return(**OTHER)


def late_on_other_level():
    return "on the level the host picked: " + late_arrival(skip=90, laps=3, limit=60, **OTHER)


def new_host_on_other_level():
    a, b = network(2)
    a.play(role="host", levels=1)
    b.play(role="join", levels=1, races=2, outstay=1, limit=60)
    first = a.results()
    a.play(role="host", **OTHER)
    both, again = b.results(), a.results()[1:]
    same_race([first[0], both[0]])
    same_race([again[0], both[1]])
    on_the_right_level([first[0], both[0]], {})
    on_the_right_level([again[0], both[1]], OTHER)
    return "the host left after a race, a new one picked another level, and the player who stayed followed"


def different_versions():
    a, b = network(2)
    a.play(role="host", levels=1)   # even though it picks a level they both have
    b.play(role="join")
    a.wait_for("SAYS The PCs have different versions of the game", 15)
    b.wait_for("SCREEN The PCs have different versions of the game", 15)
    for pc in (a, b):
        pc.game.kill()
    return "one PC has a level the other lacks, and both are told their versions differ"


BOOST, STICKY, OIL = range(3)


def used(result, car, ability):
    """When this car used the ability, and how far round the track."""
    return [(when, spot) for who, which, when, spot in result["uses"] if (who, which) == (car, ability)]


def abilities():
    """The joiner boosts and quits. Back again, it tries once more. Each PC has earned different ones."""
    a, b = network(2, WIFI)
    a.play(role="host", oil=20, sticky=40, laps=3, limit=70)
    b.play(role="join", boost=30, quit=80, laps=3)
    b.wait_for("QUIT")
    a.wait_for("SCREEN Opponent is reconnecting")
    b.game.wait(10 * PATIENCE)
    b.play(role="join", boost=30, limit=60)
    b.wait_for("REJOINED")
    ra, _, _ = agree(a, b)
    oil, sticky, boost = used(ra[0], 0, OIL), used(ra[0], 0, STICKY), used(ra[0], 1, BOOST)
    assert len(oil) == len(sticky) == len(boost) == 1 and len(ra[0]["uses"]) == 3, ra[0]["uses"]
    assert 19 < oil[0][1] < 26 and boost[0][0] < 6, ra[0]["uses"]   # the boost was before it quit, not again after
    slipped = ra[0]["slipped"]
    assert slipped[1] >= oil[0][0] + 10 and slipped[0] == -1, f"oil at {oil}, slipped {slipped}"   # again after it came back
    return f"{WIFI}: both know what was used and who last ran over the oil, and coming back gave no second boost"


def abilities_again():
    """Both keep pressing their keys. The joiner quits and comes back in between, and each ability still works every 30 seconds, no sooner."""
    a, b = network(2, WIFI)
    a.play(role="host", oil=20, again=1, laps=5, care=0.7, limit=110)
    b.play(role="join", boost=30, oil=50, again=1, quit=80, laps=5)
    b.wait_for("QUIT")
    a.wait_for("SCREEN Opponent is reconnecting")
    b.game.wait(10 * PATIENCE)
    b.play(role="join", boost=30, oil=50, again=1, limit=100)
    b.wait_for("REJOINED")
    ra, rb, _ = agree(a, b)
    waits = []
    for car, ability in (0, OIL), (1, BOOST), (1, OIL):
        times = [when for when, _ in used(ra[0], car, ability)]
        assert len(times) >= 2 and times[0] < 10, f"car {car} used {ability} at {times}"
        waits += [later - sooner for sooner, later in zip(times, times[1:])]
    assert min(waits) > 29.999 and min(waits) < 30.5, f"waited {waits}"
    replays = ra[0]["oil"], rb[0]["oil"]
    assert all(len(set(car for car, _ in spots)) == len(spots) for spots in replays[0]), f"two patches from one player: {replays[0]}"
    assert len(replays[0]) == len(used(ra[0], 0, OIL)) + len(used(ra[0], 1, OIL)) + 1, f"not one change for each use: {replays[0]}"
    # The joiner's replay starts where it came back, with both first patches
    assert replays[1] == replays[0][-len(replays[1]):] and replays[1][0] == [[0, used(ra[0], 0, OIL)[0][1]], [1, used(ra[0], 1, OIL)[0][1]]], f"replays: {replays}"
    assert ra[0]["puddles"] == rb[0]["puddles"] == 2, f"{ra[0]['puddles']} and {rb[0]['puddles']} puddles, not one from each"
    return f"{WIFI}: one quit and came back, both used theirs again after {min(waits):.2f} s at the soonest, and new oil replaced the old in the race and in both replays"


def oil_for_all():
    pcs = network(3)
    join(pcs, laps=3, oil=[60, 0, 0], boost=[0, 30, 0], limit=70)
    *results, _ = agree(*pcs)
    slipped = results[0][0]["slipped"]
    assert len(used(results[0][0], 0, OIL)) == 1 and slipped[0] == -1 and min(slipped[1:]) > 0, slipped
    times = [[len(r[0]["slips"].get(str(lane), [])) for lane in range(3)] for r in results]
    assert all(t == times[0] for t in times) and times[0][0] == 0 and min(times[0][1:]) >= 2, f"ran over it this often, by PC: {times}"
    return f"one player's oil stayed and caught both rivals on every lap, {times[0][1]} and {times[0][2]} times, and all three agree on when"


def spider_web():
    """On bad Wi-Fi, the web catches everyone on every lap, the player who comes to it on a rocket too."""
    pcs = network(3, WIFI)
    join(pcs, level=["Attic", "", ""], laps=3, boost=[0, 0, 245], limit=80)
    *results, off = agree(*pcs)
    on_the_right_level([r[0] for r in results], {"level": "Attic"})
    assert len(results[0][0]["cat"]) == 1, f"the spider set off at {results[0][0]['cat']}"
    webs = [[r[0]["webs"].get(str(lane), []) for lane in range(3)] for r in results]
    assert all([len(times) for times in w] == [3, 3, 3] for w in webs), f"caught at, by PC: {webs}"
    apart = max(abs(a - b) for w in webs[1:] for theirs, first in zip(w, webs[0]) for a, b in zip(theirs, first))
    assert apart < 0.3, f"a car was caught {apart:.2f} s apart on two PCs"
    assert off < 1.2, f"saw another car {off:.2f} from its true place"
    return f"{WIFI}: one spider, its web caught all three on every lap, one of them on a rocket, seen at most {apart:.2f} s apart, cars shown within {off * 10:.1f} cm"


def land_on_the_roof():
    """On bad Wi-Fi, the joiner flies off the ridge, lands back on the track and drives on, and the host sees all of it."""
    a, b = network(2, WIFI)
    a.play(role="host", level="Roof", care=0.6, limit=60)
    b.play(role="join", fly=1, limit=60)
    ra, rb, off = agree(a, b)
    on_the_right_level(ra + rb, {"level": "Roof"})
    shown, true = ra[0]["landings"].get("1", []), rb[0]["landings"].get("1", [])
    assert len(true) == 1, f"the joiner landed {len(true)} times"
    assert len(shown) == 1 and abs(shown[0] - true[0]) < 3, f"landed at {true}, but the host saw {shown}"
    assert ra[0]["blasts"] == rb[0]["blasts"] == 0 and ra[0]["crashes"] == [0, 0], "something exploded"
    assert off < 0.8 and ra[0]["hop"] < 1 and ra[0]["leap"] < 1, f"saw the other car {off:.2f} from its true place, hop {ra[0]['hop']:.2f}, or leap {ra[0]['leap']:.2f}"
    return f"{WIFI}: one flew off the ridge and landed at {true[0]:.0f}, the other saw it at {shown[0]:.0f}, and it leapt {ra[0]['leap'] * 10:.1f} cm at most"


def crash_counts():
    """On bad Wi-Fi, the joiner crashes, quits, comes back and crashes again. The next race counts from none."""
    a, b = network(2, WIFI)
    a.play(role="host", races=2, skip=150, full=1, limit=80)
    b.play(role="join", crash=1, quit=80)
    b.wait_for("QUIT")
    a.wait_for("SCREEN Opponent is reconnecting")
    b.game.wait(10 * PATIENCE)
    b.play(role="join", crash=1, races=2, skip=150, full=1, limit=70)
    b.wait_for("REJOINED")
    ra, rb, _ = agree(a, b, races=2)
    counts = [r["crashes"] for r in ra]
    assert counts == [[0, 2], [0, 0]] and counts == [r["crashes"] for r in rb], f"crashes in the two races: {counts}"
    return f"{WIFI}: crashed, quit, came back and crashed again, and both count 2, then none in the next race"


def change_car():
    """Between two races the host and one other change cars, one after the other, while the third is ready at once."""
    pcs = network(3, WIFI)
    join(pcs, races=2, skip=150, change=[120, 400, 0], limit=70)
    pcs[2].wait_for("SAYS Player 1 and Player 2 are choosing a car")
    pcs[0].wait_for("SAYS Player 2 is choosing a car")
    results = [pc.results() for pc in pcs]
    assert all(len(r) == 2 for r in results), f"finished {[len(r) for r in results]} races"
    for pc in pcs[:2]:
        chose = pc.wait_for("CHOSE")
        assert "stage 3 of race 1, menu 'Choose a Vehicle', ready for 1" in chose, f"a race began without them: {chose}"
    first, second = zip(*results)
    same_race(first)
    same_race(second, models=[1, 0, 1])
    return f"{WIFI}: two changed cars after a race while the third waited, and all three saw the new ones"


def watch_replay():
    """Between two races one watches the replay while the other says it's ready."""
    a, b = network(2)
    a.play(role="host", races=2, skip=150, care=0.6, watch=1, limit=60)
    b.play(role="join", races=2, skip=150, watch=2, limit=60)
    a.wait_for("SAYS Your opponent is ready.  | {space} Show Results")
    back = a.wait_for("BACK")
    assert "stage 3, ready for 1, lit Watch Replay" in back, f"space did more than bring the results back: {back}"
    agree(a, b, races=2)
    return "the hint said the other was ready, space only brought the results back, and the next race started as usual"


def leave_while_choosing():
    pcs = network(3)
    join(pcs, races=2, skip=150, leave=[0, 0, 1], stay=[2, 2, 0], limit=60)
    pcs[0].wait_for("SAYS Player 3 is choosing a car")
    pcs[2].wait_for("LEFT")
    a, b = pcs[0].results(), pcs[1].results()
    assert len(a) == len(b) == 2 and len(a[1]["times"]) == 2, "the other two didn't race on"
    same_race([a[1], b[1]])
    return "one closed the game while choosing a car, and the other two raced on"


def random_level():
    """The host picks Random. Every race is on another level than the last, and everyone is there when it starts."""
    pcs = network(3)
    join(pcs, races=3, skip=100, random=[1, 0, 0], care=0.6, limit=100)
    results = [pc.results() for pc in pcs]
    assert all(len(r) == 3 for r in results), f"finished {[len(r) for r in results]} races"
    for seen in zip(*results):
        same_race(seen)
    levels = [r["level"] for r in results[0]]
    assert levels[0] != levels[1] != levels[2], f"the same level twice running: {levels}"
    return f"three raced on {', '.join(levels)}, with the same times on all"


def two_cannot_hear_each_other():
    pcs = network(3)
    join(pcs)
    pcs[0].wait_past(60)
    for on in ("on", "off"):
        for pc in pcs[1:]:
            subprocess.run(["bridge", "link", "set", "dev", pc.port, "isolated", on], check=True)
        if on == "on":
            for pc in pcs:
                pc.wait_for("reconnecting")
            time.sleep(1)
    agree(*pcs)
    return "the connection between two of three broke, all paused, and all finished with the same times"


def fifth_player():
    pcs = network(5)
    join(pcs[:4], count=5)   # so nobody presses space
    pcs[3].wait_for("SAYS Press")
    pcs[4].play(role="join")
    pcs[4].wait_for("SAYS This race is full")
    for pc in pcs:
        pc.game.kill()
    return "a fifth player is told the race is full"


def drawn(leaver=0, count=4, change=0, **how):
    """These players race, and the host's screen is drawn on the graphics card. Only runs when asked for by name."""
    pcs = network(count)
    pcs[0].play(role="host", players=count, limit=140, level=os.environ.get("ROOM", ""), **how)
    for i, pc in enumerate(pcs[1:]):   # these find the host whenever it gets its turn on the card
        pc.play(role="join", players=count, limit=400, races=2 if change else 1, change=change if i == 0 else 0, stay=count - (1 if leaver and count > 3 else 0), crash=1, care=0.85 - 0.1 * i, laps=how.get("laps", 1), quit=leaver if i == 2 else 0)
    pcs[0].game.wait(500)
    time.sleep(0.2)
    for pc in pcs:
        pc.game.kill()
    seen = [line[2:] for line in pcs[0].lines if "FRAMES" in line]
    assert seen, "\n".join(pcs[0].lines[-8:])
    return "\n      ".join([f"{count} players", *seen])


def speed():
    return drawn(drawn=1, crash=1)


def shots():
    folder = os.path.abspath(os.environ["SHOTS"])
    return drawn(leaver=300, count=int(os.environ.get("PLAYERS", 4)), change=600, shots=folder, laps=3, carry=2, boost=10, sticky=70, oil=130)


def main():
    if "--inside" not in sys.argv:   # become root of a private network of our own, not of the PC
        os.execvp("unshare", ["unshare", "-Urn", "--kill-child", sys.executable, __file__, "--inside", *sys.argv[1:]])
    global APP
    if APP:
        APP = app_with_player(APP)
    wanted = [a for a in sys.argv[1:] if a != "--inside"]
    by_name = {speed: 4, shots: 4}
    everything = {   # and how many PCs each needs
        fifth_player: 5, four_on_bad_wifi: 4, one_of_four_cut: 4, one_of_four_quits: 4, two_of_four_quit: 4, host_of_four_quits: 4, host_gone_for_good: 4,
        back_too_late: 3, late_arrival: 3, late_on_other_level: 3, three: 3, oil_for_all: 3, spider_web: 3, random_level: 3, two_cannot_hear_each_other: 3,
        rematch: 2, land_on_the_roof: 2, change_car: 3, leave_while_choosing: 3, watch_replay: 2, crash_counts: 2, other_level: 2, new_host_on_other_level: 2, different_versions: 2, quit_and_return: 2, wrong_button: 2, host_quits: 2, same_button: 4, pause: 2, abilities: 2, abilities_again: 2, bad_wifi: 2, cut: 2}
    scenarios = [s for name in wanted for s in [*everything, *by_name] if s.__name__ == name] or list(everything)
    everything |= by_name
    failed = []

    seats, free = threading.Condition(), [MOST_AT_ONCE]

    def run(scenario):
        try:
            print(f"ok    {scenario.__name__}: {scenario()}", flush=True)
        except Exception as problem:
            failed.append(scenario.__name__)
            print(f"FAIL  {scenario.__name__}: {problem}", flush=True)
        with seats:
            free[0] += everything[scenario]
            seats.notify_all()

    threads = [threading.Thread(target=run, args=(s,)) for s in scenarios]
    for t, scenario in zip(threads, scenarios):
        with seats:
            seats.wait_for(lambda: free[0] >= everything[scenario])
            free[0] -= everything[scenario]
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
    print("FAILED" if failed else "All network checks passed")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()

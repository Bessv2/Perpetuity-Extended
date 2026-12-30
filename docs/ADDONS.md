# Add-ons for Perpetuity Extended

Another VISE script can bring its own jobs for John Dog to pass on, and can
react to every job the player takes. Add-ons are ordinary scripts. They load in
any order and can be removed at any time. Nothing in Perpetuity Extended needs
to be edited, so updating it won't remove them.

Needs Perpetuity Extended 1.0.0 RC15 or newer and VISE 0.9.7 or newer.

## A complete example

Save this as `scripts/DinerJobs.luau`.

```luau
-- One job, and a line in vise.log when it is done.
local due = true
vise.events.on("perpetuityextended:ready", function() due = true end)

vise.events.on("perpetuityextended:job_finished", function(job)
    if job.mod == "Diner Jobs" then vise.log("Rosa paid $" .. job.earned) end
end)

local function add()
    local ran, ok, reason = pcall(vise.exports.call, "perpetuityextended.add_job", {
        mod = "Diner Jobs", id = "dinerjobs.rosa",
        client = "Rosa Quintero", target = "Walt Avery",
        letter = "He has eaten here for nine years and never once paid.",
        place = "Rosa's Diner", x = -300.2, y = 2298.9, z = 3.5,
        guards = 2, fee = 1500, bonuses = {"quiet", "clean"},
    })
    if not ran then vise.log("Perpetuity Extended didn't answer: " .. tostring(ok))
    elseif not ok then vise.log("Job refused: " .. tostring(reason)) end
end

vise.on_tick(function()
    if due and vise.exports.has("perpetuityextended.add_job") then
        due = false
        add()
    end
    vise.wait(1000)
end)
```

The check in `on_tick` means it doesn't matter which script loads first.

## Bring a job

`vise.exports.call("perpetuityextended.add_job", job)` returns `true`, or
`false` and a reason in plain words.

| Field | Rule |
|---|---|
| `mod` | Required. Your mod's name, up to 32 characters. The letter shows it. |
| `id` | Required and unique, up to 64 letters, numbers, dots or dashes. Start it with your mod's name. |
| `client` | Required, up to 32 characters. Who wants it done. Signs the letter. |
| `target` | Required, up to 26 characters. |
| `place` | Required, up to 32 characters. |
| `letter` | Required, up to 900 characters. The mod adds directions and the number of guards. |
| `x`, `y`, `z` | Required. An outdoor spot at street level with room around it, at least 230 m from any gang operation. |
| `guards` | 2, 3 or 4. Default 2. |
| `fee` | $100 to $25,000, rounded down to $25. Each bonus pays about half the fee. |
| `bonuses` | Two different ones out of `quiet`, `clean`, `cold`, `fast`, `study`, `identify` and `solo`. Default `quiet` and `clean`. |
| `again` | `true` lets the job come back. Otherwise it is offered until it is done once per campaign. |

- Adding the same `id` again replaces the waiting job.
- `vise.exports.call("perpetuityextended.remove_job", id)` takes back a job that
  hasn't been offered yet. It returns `false` and a reason once the player has
  been offered the job, or when no waiting job has that `id`.
- One mod can have 20 jobs waiting. All mods together can have 60.
- John writes first in a new campaign. After that, he and the other mods take
  turns. His 50 letters stay in order.

## React to jobs

| Event | When |
|---|---|
| `perpetuityextended:ready` | A campaign has loaded. |
| `perpetuityextended:job_offered` | A letter arrives. |
| `perpetuityextended:job_accepted` | The player takes the job. |
| `perpetuityextended:target_found` | The target is identified. |
| `perpetuityextended:job_finished` | The job is done and the fee is set. Adds `earned` and `bonuses_met`. `saved` is `true` when the target lived because the player protected him. |
| `perpetuityextended:job_closed` | It ended without a fee. Adds `reason`: `passed`, `abandoned`, `lost` or `let_go`. |

Each job event carries `id`, `mod` (`john` for his own), `target`, `place`,
`x`, `y`, `z`, `guards`, `fee`, `active` and `found`.

`vise.exports.call("perpetuityextended.job")` returns the same details for the
current job, or `nil` when there is none.

Listeners can't call the game. Set a flag in the listener and act on it in your
next `on_tick`, as the example does.

## What to expect

- You get copies. Changing one doesn't change the running job.
- A job that has been offered is saved with the campaign. If the player removes
  your script halfway, they can still finish it.
- Only the target and the target's own guards are tougher than usual. An add-on
  can't change that.
- An error in your script doesn't stop Perpetuity Extended.
- Players can turn this off in **Options > Jobs and alerts > Jobs from other
  mods**. **Options > Compatibility** lists who brought jobs, and why one was
  refused.
- An added job is always "find the target, kill the target". Added targets have
  no conversation yet.

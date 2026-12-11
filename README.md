# Packet Routing XR

**Team:** Shane Dixon, Darius Aniculaesei and Seanan Fitzpatrick

**Class group:** TU856, Year 4 · **Module:** CMPU4030, Games Engines 1 · TU Dublin

Our student numbers are in the submission ZIP.

[![Watch Packet Routing XR on YouTube](https://i.ytimg.com/vi/lYMHpnFTsm8/hqdefault.jpg)](https://www.youtube.com/watch?v=lYMHpnFTsm8)

## Our idea

We made an educational XR game based on packet routing from Data Communications. You start at a router with a packet and a routing table. You use a wand to send the packet to the next router and keep going until it reaches the destination PC.

## How it teaches

The aim is to understand the difference between the destination and the next hop. You work out which address range the packet belongs to and send it to the router on that row. At the last hop you pick the PC with the exact destination IP.

The first packet has hints. Then you try a different destination on your own. If you get it wrong, the game explains which entry to follow and lets you try again.

After the two tutorial packets, you get a new network each round. The routers move towards you and you have 12 seconds to make each choice. A correct hop earns a point. A wrong hop or running out of time costs one of your three lives for that round.

## How to play

- **Quest controllers.** Use the trigger to select **Start Tutorial**. Grab the wand with the grip button. Aim until the laser turns green, then pull the trigger or flick your wrist down to send the packet.
- **Bare hands.** Pinch to select a menu button. Make a fist near the wand to grab it with either hand. Flick to send the packet, or aim with the wand and pinch with your free hand. To put it down, point at the floor and hold your palm open.
- On a laptop, open [ca/project.godot](ca/project.godot) in Godot 4.7, press F5 and click the routers.
- In **Settings** you can switch between light and dark mode and change the music volume.

## Screenshots

These are from the laptop version.

The first packet is going to `10.0.0.20`. The last number, 20, is between 16 and 23, so Router B is the next hop.

![Guided packet at Router A](screenshots/tutorial.png)

A wrong hop costs a life in a timed round. The board shows which range the destination falls in.

![Routing table and feedback after a wrong hop](screenshots/wrong-hop.png)

At the last router, pick the PC that matches the packet's destination.

![The two PCs at the last hop](screenshots/pc-hop.png)

## How it works

The packet keeps its destination IP for the whole trip. Each router has its own dictionary. It checks for an exact address first, then the group of eight containing that address. In the first tutorial, Router A sends `10.0.0.20` to Router B. Router B has an exact entry for that PC and can deliver it. After a wrong choice, the packet stays at the same router.

We build random routes backwards. We start with the PCs, then add routers that already have somewhere to send a packet. The other choices lead to their own PCs too. Rounds start at 3–4 hops and can reach 8.

In Godot, a ray from the tip of the wand tells us which target the player aimed at. The board checks the choice. On a correct shot, a tween moves the orange packet to the target before the next table appears.

## Classes, assets and sources

| Class or asset | Where it came from |
|---|---|
| [Packet and routing scripts](ca/routing) | Our game logic. `router_a` and `routing_network` hold the tutorial tables. `address_group` matches a range and `packet` records each hop. |
| [Tutorial level](ca/routing/levels/level_1.tres), `routing_level`, `routing_session`, `network_generator` | Our tutorial data, scoring and random networks. |
| [Routing board and demo scene](ca/routing/demo) | Our menus, targets, timer and feedback. We started the XR setup from Bryan Duggan’s [Godó Hands](https://github.com/skooter500/hands). |
| [Router](ca/routing/demo/router_model.tscn), [PC](ca/routing/demo/pc_model.tscn) and [wand](ca/routing/wand.tscn) | Models we built from Godot meshes. |
| [Pickable wand](ca/routing/pickable_wand.tscn), [hand pickup](ca/routing/hand_wand_pickup.gd) and [open-palm pose](ca/routing/open_palm.tres) | We adapted the pickup from [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools) and used Malcolm Nixon’s [Hand Pose Detector](https://github.com/Malcolmnixon/GodotXRHandPoseDetector) for hand input. |
| [XR action map](ca/openxr_action_map.tres) and Quest support | From the Godó Hands setup. [Godot OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) provides the Quest extensions, including passthrough. |
| [Soundtrack and answer sounds](ca/audio) | Darius made the looping music in FL Studio. The two short sound effects are our cues for a correct or wrong answer. |

## What we’re most proud of

All three of us tried the game on Quest 2 and Quest 3. In the first version we could find the exact same number in the table and shoot whichever router was beside it. That felt too easy for a Data Communications exercise. We kept the two targets and changed the tables to use ranges. Now we can hand someone the headset and ask, “Why does this packet go to Router B?” There’s a reason they can point to on the board.

## What we learned

After trying it on the headsets, we wanted to cast with a flick of the wrist, like a spell. With bare hands the laser could be on the right router just before the flick and off it by the time the shot registered. Keeping the last target for a fraction of a second made the gesture possible. It also helped that the routing code was separate. We could check the packet’s route on a laptop, then use our headset time to work on how the wand felt.

## References

Our starting point was the [Games Engines 1 brief and class examples](https://github.com/skooter500/xr26). The libraries we used are linked beside the assets above. Our [original proposal](https://github.com/Shanejboy316/CA-XR26-Shane-Darius-Seanan/blob/06beea7/README.md) shows the first version of the idea.

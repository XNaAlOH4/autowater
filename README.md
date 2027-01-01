# Autowater

This project was made just to automate the watering of potted plants when I go away.

## First steps

First off, I think I will just set the auto watering to be 1x every 2 or 3 days just so overwatering is not an issue, I will need to test how fast the plant's soil dry out to confirm this.

But for now, with no moisture sensor, a set watering schedule should work for a short while.

I will also need to confirm the amount of water given per plant.

Ideally, I would also want a way to control the watering when I am away, but that will probably take too long to test and perfect.

## Prototype 1

It currently works with:
1. Solar cell array telling day/night cycle
2. Decision on watering happens when solar cells go from low to high
3. Sleep mode should help minimise power draw

But,
1. it needs a constantly ON 5V power source,
2. the wiring is all over the place

Next steps
1. I will try to put a MOSFET between the batteries and the 5V boost converter to minimise power losses during conversion.
2. Power the stm32 off of battery as well

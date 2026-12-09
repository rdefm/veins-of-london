# archie_deal_corsa_1

```json
{
  "id": "archie_deal_corsa_1",
  "start": "main",
  "branches": {
    "main": {
      "title": "Start",
      "cards": [
        {
          "key": "c1",
          "type": "narration",
          "text": "Player meets Archie, who tells them why they definitely wanted the player there for this deal; new buyer offering 30% above market price for {item}. Asks player to keep an eye out, and be ready to jump in if things go south."
        },
        {
          "key": "c2",
          "type": "narration",
          "text": "Archie asks player if they spot anything immediately; response options vary based on observation roles. One observation is the car.\n\nThen have options for how player chooses to prep / wait for the deal (stand next to Archie and keep an eye out, hide somewhere near Archie ready to jump out, stroll around pretending to be a shopper and see if you spot anything).\nIf they spotted the car, immediately have the option to check it out. If not, give option to check it out when strolling around or keeping an eye out.",
          "choices": [
            {
              "id": "option1",
              "label": "Stand next to Archie",
              "result_text": "",
              "goto": {
                "branch": "stand_with_archie"
              }
            },
            {
              "id": "option2",
              "label": "Hide, ready to jump in if Archie needs it",
              "result_text": "",
              "goto": {
                "branch": "hide"
              }
            },
            {
              "id": "option3",
              "label": "Stroll around and see what you spot",
              "result_text": "",
              "goto": {
                "branch": "stroll"
              }
            },
            {
              "id": "option4",
              "label": "Check out the suspicious car",
              "result_text": "",
              "requires": {
                "observed": {
                  "id": "first_observation",
                  "ore": "physics",
                  "atLeast": 1
                }
              },
              "goto": {
                "branch": "suspicious_car"
              }
            }
          ],
          "observe": "first_observation"
        }
      ]
    },
    "stand_with_archie": {
      "title": "",
      "cards": [
        {
          "key": "c3",
          "type": "narration",
          "text": "Player stands with Archie, trying to look menacing in case the buyer is dodgy, but also trying to not stand out and look like a weirdo or thug to everyday shoppers. \nObservation rolls for player to spot things that may be worrying; some rolls (maybe failed rolls?) just show people reacting to them and how ridiculous they look)"
        },
        {
          "key": "c8",
          "type": "narration",
          "text": "Buyer arrives. Observation rolls about the buyer.\nPlayer options: let Archie handle the sale, keep an eye out for an ambush, get ready for a fight. All end up being harmless, unless failed roll on 'get ready for a fight' where buyer is a bit weirded out.\n\nDeal goes ahead."
        }
      ]
    },
    "hide": {
      "title": "",
      "cards": [
        {
          "key": "c4",
          "type": "narration",
          "text": "Player hides behind some large bins nearby. Observations for them to try and understand what's happening nearby, as they try to understand if they need to jump out."
        },
        {
          "key": "c7",
          "type": "narration",
          "text": "Archie speaks up very loudly greeting the buyer (so player can hear). Maybe play up Archie's word choice and volume, so the buyer is a bit weirded out (as are some passersby). \nNew observation rolls, give player option to jump out ready for a fight. In this variation, the buyer is genuine and just in a rush, so they seem weirded out. Have the option to try and smooth things over. \nIf successful the buyer pays and leaves; Archie muses that you both may have scared off a legit returning customer.\nIf unsuccessful the buyer backs out and walks away. Archie sighs, and offers to get you both a Gregg's sausage roll as a pick me up."
        }
      ]
    },
    "stroll": {
      "title": "",
      "cards": [
        {
          "key": "c5",
          "type": "narration",
          "text": "Player can stroll around, some observation rolls to try and spot anything concerning. As they stroll they come across the car."
        }
      ],
      "then": {
        "branch": "suspicious_car"
      }
    },
    "suspicious_car": {
      "title": "",
      "cards": [
        {
          "key": "c6",
          "type": "narration",
          "text": "At the entrance to the supermarket, Player comes across the suspicious car; lights on, engines running. Near enough to the deal to be a decent getaway car spot.\nObservation rolls can reveal:\n-  car is empty, \n- it's a family car (bumper stickers, snack wrappers on the floor, some toys and a school notebook in the back).\n- keys in ignition, engine on, no one watching it; seems less a getaway vehicle and more a theft waiting to happen.\n\nPlayer options; go back to Archie (options to hide or stand with Archie), find a spot where you can see both Archie and the car and wait."
        },
        {
          "key": "c9",
          "type": "narration",
          "text": "Player chose 'find a spot where you can see both Archie and the car and wait'.\nPlayer is on edge keeping an eye out. Then hears a shouting voice coming from the supermarket. Man with goggles on his forehead comes running out of supermarket shouting \"How can they all be occupied?! I'm busting!\". Jumps into car and drives off in search of a toilet.\n\nWith that sorted, player has option to go and stand with Archie, or hide near Archie ready to jump out if needed."
        }
      ]
    }
  },
  "_layout": {
    "b:stand_with_archie": [
      597,
      -142
    ],
    "b:hide": [
      588,
      109
    ],
    "b:stroll": [
      566,
      434
    ],
    "b:suspicious_car": [
      585,
      686
    ]
  },
  "observations": {
    "first_observation": {
      "blocks": {
        "physics": {
          "tiers": [
            {
              "base": 0.55,
              "text": "Same, but add more info"
            },
            {
              "base": 0.7,
              "text": "You spot a car nearby, at the entrance to the supermarket. The lights are on and the engine is still running."
            }
          ],
          "miss": ""
        }
      }
    }
  }
}
```

-- Alvarium: when the Pixel Buds connect, make them the default output.
-- Only once per connection: a profile switch (the mic opening for a call or
-- Hey Muse puts the Buds in headset mode) re-adds the output, and that
-- shouldn't undo a default you picked by hand while they were connected.
-- Turned on by ~/.config/wireplumber/wireplumber.conf.d/51-alvarium-buds-default.conf

-- Buds are recognised by name ("Pixel Buds", "Pixel Buds Pro"...), so any
-- pair works without a hardcoded address. pending holds the address of the
-- Buds that just connected, as it appears in their node names.
local pending = nil

local function is_buds (props)
  local label = ((props ["device.description"] or "") .. " " .. (props ["device.alias"] or "")
                 .. " " .. (props ["api.bluez5.alias"] or "")):lower ()
  return label:find ("pixel%s*buds") ~= nil
end

SimpleEventHook {
  name = "alvarium/buds-connected",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "device-added" },
      Constraint { "device.name", "#", "bluez_card.*" },
    },
  },
  execute = function (event)
    local props = event:get_subject ().properties
    if not is_buds (props) then return end
    pending = props ["device.name"]:sub (#"bluez_card." + 1)
  end
}:register ()

SimpleEventHook {
  name = "alvarium/buds-output-added",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "node-added" },
      Constraint { "media.class", "=", "Audio/Sink" },
      Constraint { "node.name", "#", "bluez_output.*" },
    },
  },
  execute = function (event)
    if not pending then return end
    local name = event:get_subject ().properties ["node.name"]
    if name:sub (1, #"bluez_output." + #pending) ~= "bluez_output." .. pending then return end
    pending = nil
    local om = event:get_source ():call ("get-object-manager", "metadata")
    local metadata = om:lookup { Constraint { "metadata.name", "=", "default" } }
    if not metadata then return end
    metadata:set (0, "default.configured.audio.sink", "Spa:String:JSON",
                  Json.Object { ["name"] = name }:to_string ())
    Log.info ("alvarium: Pixel Buds connected, default output is now " .. name)
  end
}:register ()

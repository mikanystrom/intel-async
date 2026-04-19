(cast3-file
  (interface "NilChannelSender"
    (type-opaque "T" (process-type
        (port "Sync" + (nil-type)))))
  (interface "NilChannelReceiver"
    (type-opaque "T" (process-type
        (port "Sync" - (nil-type))))))

(cast3-file
  (interface "ExternalScheme"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "ExternalScheme" (exports "ExternalScheme")
    (reveal "T" (external-process (binding "scheme" "ext-printer")))))

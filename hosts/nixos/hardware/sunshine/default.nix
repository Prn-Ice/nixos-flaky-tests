{
  config,
  lib,
  pkgs,
  ...
}:
let
  isKde = config.my.desktop == "kde";
  isNoNvidia = builtins.elem "no-nvidia" config.system.nixos.tags;

  virtualName = "sunshine";
  virtualOutput = "Virtual-${virtualName}";

  sunshineVdisplay = pkgs.callPackage ./sunshine-vdisplay.nix { inherit virtualName; };
  sunshineGnome = pkgs.callPackage ./sunshine-gnome.nix { };

  # Workaround for LizardByte/Sunshine#6153 & #6170 (upstream PR #6156):
  # On Mesa 26.3+ RADV, transitioning an imported DMA-BUF from VK_IMAGE_LAYOUT_UNDEFINED
  # discards/zeroes its contents, producing a black stream in Moonlight.
  # Acquire from VK_IMAGE_LAYOUT_GENERAL and release back to VK_QUEUE_FAMILY_EXTERNAL.
  # Drop this patch once nixpkgs updates Sunshine past PR #6156.
  sunshineVulkanPatch = pkgs.writeText "sunshine-vulkan-preserve-scanout.patch" ''
    diff --git a/src/platform/linux/vulkan_encode.cpp b/src/platform/linux/vulkan_encode.cpp
    --- a/src/platform/linux/vulkan_encode.cpp
    +++ b/src/platform/linux/vulkan_encode.cpp
    @@ -795,12 +795,14 @@ namespace vk {
           VkCommandBufferBeginInfo begin_ci = {.sType = VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
           begin_ci.flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
           VK_CHECK(vkBeginCommandBuffer(cmd_buf, &begin_ci));
     
    -      // Transition source image to SHADER_READ_ONLY
    +      // Acquire the imported buffer from the exporting device. Its contents are valid,
    +      // so the old layout must describe what the producer left behind (GENERAL), never
    +      // UNDEFINED, which would allow the driver to discard them.
           VkImageMemoryBarrier src_barrier = {.sType = VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
           src_barrier.srcAccessMask = 0;
           src_barrier.dstAccessMask = VK_ACCESS_SHADER_READ_BIT;
    -      src_barrier.oldLayout = VK_IMAGE_LAYOUT_UNDEFINED;
    +      src_barrier.oldLayout = VK_IMAGE_LAYOUT_GENERAL;
           src_barrier.newLayout = VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
           src_barrier.image = src.image;
           src_barrier.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
    @@ -849,7 +851,20 @@ namespace vk {
           uint32_t gx = (frame->width + 15) / 16;
           uint32_t gy = (frame->height + 15) / 16;
           vkCmdDispatch(cmd_buf, gx, gy, 1);
     
    +      // Release the buffer back to the exporting device in the layout it owns, so the
    +      // producer can reuse it. The next frame acquires it from GENERAL again.
    +      VkImageMemoryBarrier release_barrier = {.sType = VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
    +      release_barrier.srcAccessMask = VK_ACCESS_SHADER_READ_BIT;
    +      release_barrier.dstAccessMask = 0;
    +      release_barrier.oldLayout = VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;
    +      release_barrier.newLayout = VK_IMAGE_LAYOUT_GENERAL;
    +      release_barrier.image = src.image;
    +      release_barrier.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
    +      release_barrier.srcQueueFamilyIndex = vk_dev.compute_qf;
    +      release_barrier.dstQueueFamilyIndex = VK_QUEUE_FAMILY_EXTERNAL;
    +      vkCmdPipelineBarrier(cmd_buf, VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT, VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT, 0, 0, nullptr, 0, nullptr, 1, &release_barrier);
    +
           VK_CHECK(vkEndCommandBuffer(cmd_buf));
     
           // Submit with timeline semaphore signaling for FFmpeg
  '';

  # Fix portal D-Bus deadlock when Qt6 / GLib default GMainContext is active or contended:
  # connect_to_portal() previously created g_main_loop_new(nullptr, FALSE) on the global
  # default context, hanging indefinitely in g_main_context_wait_internal() on Moonlight connect.
  sunshinePortalContextPatch = pkgs.writeText "sunshine-portal-dedicated-gmaincontext.patch" ''
    diff --git a/src/platform/linux/portalgrab.cpp b/src/platform/linux/portalgrab.cpp
    --- a/src/platform/linux/portalgrab.cpp
    +++ b/src/platform/linux/portalgrab.cpp
    @@ -231,7 +231,16 @@ namespace portal {
          * @return 0 when a portal session is ready; nonzero when D-Bus or portal setup fails.
          */
         int connect_to_portal() {
    -      g_autoptr(GMainLoop) loop = g_main_loop_new(nullptr, FALSE);
    +      g_autoptr(GMainContext) context = g_main_context_new();
    +      g_main_context_push_thread_default(context);
    +      struct context_pop_guard_t {
    +        GMainContext *ctx;
    +        ~context_pop_guard_t() {
    +          g_main_context_pop_thread_default(ctx);
    +        }
    +      } context_guard {context};
    +
    +      g_autoptr(GMainLoop) loop = g_main_loop_new(context, FALSE);
           g_autofree gchar *session_path = nullptr;
           g_autofree gchar *session_token = nullptr;
           create_session_path(conn, nullptr, &session_token);
  '';

  sunshinePatched = pkgs.sunshine.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      sunshineVulkanPatch
      sunshinePortalContextPatch
    ];
  });
in
{
  # Allow virtual PlayStation/HID controllers (uhid) for Sunshine input emulation.
  # hardware.uinput.enable is already set by services.sunshine.
  services.udev.extraRules = ''
    KERNEL=="uhid", GROUP="input", MODE="0660", OPTIONS+="static_node=uhid", TAG+="uaccess"
  '';

  environment.systemPackages = if isKde then [ sunshineVdisplay ] else [ sunshineGnome ];

  services.sunshine = {
    enable = true;
    package = sunshinePatched;
    autoStart = isKde;
    capSysAdmin = false;
    openFirewall = true;

    settings = {
      capture = if isKde then "kwin" else "portal";
      output_name = if isKde then virtualOutput else "Meta-0";
    }
    // lib.optionalAttrs (!isKde) {
      # GNOME has no native tray; Sunshine's Qt6 tray fails to init and its QApplication
      # GLib dispatcher should not run in a headless/portal user service.
      system_tray = "disabled";
    }
    // lib.optionalAttrs (!isNoNvidia) {
      encoder = "nvenc";
    };

    applications = {
      env = {
        PATH = "$(PATH):$(HOME)/.local/bin";
      };
      apps =
        if isKde then
          [
            {
              name = "Desktop (Extended)";
              image-path = "desktop.png";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start extend";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
            {
              name = "Desktop (Virtual Only)";
              image-path = "desktop.png";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start only";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
            {
              name = "Steam Big Picture";
              image-path = "steam.png";
              detached = [ "steam steam://open/bigpicture" ];
              auto-detach = "true";
              wait-all = "true";
              exit-timeout = "5";
              prep-cmd = [
                {
                  do = "${lib.getExe sunshineVdisplay} start only";
                  undo = "${lib.getExe sunshineVdisplay} stop";
                }
              ];
            }
          ]
        else
          [
            {
              name = "Desktop";
              image-path = "desktop.png";
            }
            {
              name = "Steam Big Picture";
              image-path = "steam.png";
              detached = [ "steam steam://open/bigpicture" ];
              auto-detach = "true";
              wait-all = "true";
              exit-timeout = "5";
            }
          ];
    };
  };
}

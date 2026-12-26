# "own/x" = drawn in the builder.
# Material Symbols name -> IBM Carbon icon (32 px grid). "x/off" = icon x with a Carbon-style slash.
C = dict(p.split(":") for p in """
account_balance:bank--vault account_circle:user--avatar action_key:mac--command activity_zone:center--square ad:bullhorn add:add add_reaction:face--add add_triangle:triangle--outline
adjust:settings--adjust ads_click:touch--1 air:windy airwave:waveform anchor:navaid--seaplane android:mobile animated_images:folders animation:meter--alt api:api apps:apps
arrow_back:arrow--left arrow_cool_down:temperature--min arrow_downward:arrow--down arrow_drop_down:caret--down arrow_forward:arrow--right arrow_range:arrows--horizontal arrow_right_alt:arrow--right
arrow_upward:arrow--up arrow_warm_up:temperature--max aspect_ratio:fit-to-screen assignment:list--boxes assistant:magic-wand assistant_navigation:compass auto_stories:book autoplay:play av_timer:timer
award_star:trophy backspace:delete
battery_android_0:battery--empty battery_android_1:battery--low battery_android_2:battery--quarter battery_android_3:battery--half battery_android_4:battery--half battery_android_5:battery--75 battery_android_6:battery--full battery_android_full:battery--full
battery_charging_60:battery--charging battery_charging_80:battery--charging battery_charging_full:battery--charging
bedtime:asleep block:error--outline bluetooth:bluetooth bluetooth_connected:bluetooth/dots bluetooth_disabled:bluetooth--off blur_on:fade bolt:flash bookmark_heart:bookmark bottom_app_bar:open-panel--bottom box:box
brightness_6:brightness-contrast brightness_7:light browse:grid browse_activity:activity bubble:chat bubble_chart:chart--bubble bug_report:debug calculate:calculator calendar_month:calendar call:phone
call_to_action:open-panel--bottom camera:camera capture:center--square category:category cell_tower:cell-tower center_focus_strong:center--circle center_focus_weak:center--square charger:plug chat:chat
check:checkmark check_circle:checkmark--outline check_indeterminate_small:subtract checklist:list--checked chevron_left:chevron--left chevron_right:chevron--right circle:circle--outline clear:close clear_day:sun
clock_loader_40:time clock_loader_60:chart--pie close:close cloud:cloud cloud_lock:security cloudy_snowing:snow code:code coffee:cafe colorize:eyedropper colors:color-palette compare:compare computer:screen
construction:tools content_copy:copy content_cut:cut content_paste:paste content_paste_search:paste contrast:contrast cookie:cookie counter_1:number--small--1 counter_2:number--small--2 create:edit crop:crop cut:cut
cycle:renew dangerous:warning--hex dark_mode:moon date_range:calendar delete:trash-can delete_forever:trash-can delete_sweep:trash-can deployed_code_update:package description:document device_thermostat:temperature
devices:devices docs:document document_scanner:scan done:checkmark done_outline:checkmark download:download downloading:snowflake drag_pan:move drive_folder_upload:folder--parent edit:edit empty_dashboard:own/gaps
energy_savings_leaf:sprout eraser_size_2:erase eraser_size_3:erase eraser_size_4:erase eraser_size_5:erase error:warning ev_shadow:shadow exclamation:warning expand:arrows--vertical expand_more:chevron--down
experiment:chemistry favorite:favorite file_open:launch file_present:document--attachment filter:filter fingerprint:fingerprint-recognition fit_width:fit-to-width flash_off:flash--off flash_on:flash foggy:fog
folder_copy:folders folder_managed:folder--details format_bold:text--bold format_color_text:text--color format_paint:paint-brush format_quote:quotes format_size:text--scale forum:forum frame_person_mic:user--identification
fullscreen_exit:minimize function:function functions:sigma gamepad:game--console games:game--wireless gesture:draw girl:user gpp_bad:security/off gradient:gradient graph_6:network--3 graphic_eq:waveform hardware:chip
headphones:headphones headset:headset hearing:hearing heart_check:favorite height:arrows--vertical help:help hide:view--off hide_image:no-image high_density:draggable highlight:text--highlight
highlight_keyboard_focus:keyboard highlight_mouse_cursor:cursor--1 history:recently-viewed history_toggle_off:recently-viewed/off home:home humidity_low:rain-drop ifl:shuffle image:image image_search:image--search
imagesmode:image info:information input:login instant_mix:settings--adjust inventory:checkmark invert_colors:contrast ios:apple keep:pin keep_off:pin/xoff key:password key_off:password/xoff key_vertical:password
keyboard:keyboard keyboard_alt:keyboard keyboard_arrow_down:chevron--down keyboard_arrow_up:chevron--up keyboard_hide:keyboard--off keyboard_return:text--new-line lan:network--4 landscape:image language:globe
layers:layers light:idea light_mode:sun line_curve:curved-line--solid line_end:line--thin link:link link_off:unlink linked_services:connect list:list--bulleted local_fire_department:fire location_chip:location
location_on:location lock:locked lock_clock:locked logout:logout loupe:zoom--in media_output:audio-console memory:chip menu:menu menu_open:side-panel--open message:chat mic:microphone mic_external_on:microphone
mic_off:microphone--off mode:edit monitor:screen monitoring:chart--line more_vert:overflow-menu--vertical mouse:own/mouse movie:video music_cast:hearing music_note:music nearby:radar nest_clock_farsight_analog:time
network_wifi:wifi network_wifi_1_bar:wifi/1 network_wifi_2_bar:wifi/2 network_wifi_3_bar:wifi/3 neurology:chart--network news:document--view night_sight_auto:asleep no_photography:camera/off note_stack:stickies
notes:notebook notification_sound:notification notifications:notification notifications_active:notification notifications_paused:notifications-paused numbers:hashtag opacity:opacity open_in_new:launch
overview:grid overview_key:grid pace:time page_header:application partly_cloudy_day:partly-cloudy password_2:password pause:pause people:user--multiple person:user phone:phone photo:image photo_camera:camera
picture_as_pdf:document--pdf pin:pin planner_review:chip play_arrow:play point_scan:center--circle policy:rule power:plug power_settings_new:power priority_high:warning privacy:security public:earth push_pin:pin
question_mark:unknown queue_music:playlist radio:radio rainy:rain rainy_light:rain--drizzle readiness_score:pressure recenter:center-to-fit rectangle:square--outline refresh:renew remove:subtract remove_done:checkmark/xoff
reset_wrench:tools restart_alt:restart right_panel_open:right-panel--open rotate_right:rotate--clockwise routine:brightness-contrast rule:rule save:save scale:scales schedule:time school:education score:chart--bar
screen_record:recording screenshot:screen screenshot_frame_2:fit-to-screen screenshot_monitor:screen screenshot_region:crop search:search search_activity:zoom--area security:security select_window:select--window
service_toolbox:tool-box settings:settings settings_applications:settings settings_ethernet:network--4 settings_power:power settings_suggest:settings--services shapes:shapes shelf_auto_hide:open-panel--bottom
shift:mac--shift shop:shopping--bag side_navigation:side-panel--open signal_wifi_0_bar:wifi/0 signal_wifi_4_bar:wifi signal_wifi_bad:wifi--off signal_wifi_off:wifi--off signal_wifi_statusbar_not_connected:wifi/2
skip_next:skip--forward skip_previous:skip--back sleep:snooze smartphone:mobile snowing:snowflake snowing_heavy:snowflake source:folder--details speaker:volume--up speed:meter--alt split_scene:split-screen
splitscreen_bottom:row splitscreen_left:open-panel--left splitscreen_right:open-panel--right spoke:tree-view square_dot:center--square start:play stop:stop store:store stream:radio subdirectory_arrow_left:text--new-line
sunny_snowing:snow--scattered support:help-desk swap_horiz:arrows--horizontal swap_vert:arrows--vertical sync:renew sync_alt:arrows--horizontal sync_saved_locally:save tab:new-tab target:center--circle terminal:terminal
text_format:text--font texture:image thermometer:temperature thunderstorm:thunderstorm timelapse:hourglass timer:alarm timer_10:alarm timer_off:alarm/off toast:open-panel--bottom today:event token:chip
toolbar:open-panel--top tooltip:chat touch_long:touch--1-down translate:translate travel_explore:globe tune:settings--adjust tv_options_input_settings:settings--services unfold_more_double:chevron--sort update:update-now
vertical_align_bottom:align--vertical-bottom vertical_align_top:align--vertical-top vertical_distribute:distribute--vertical-center video_settings:video videocam:video videocam_off:video--off view_column:own/nogaps
visibility:view visibility_off:view--off volume_off:volume--mute volume_up:volume--up voting_chip:checkbox--checked vpn_key:password vpn_key_off:password/xoff vpn_lock:locked vpn_lock_2:vpn--connection wallpaper:image
wallpaper_slideshow:presentation-file wand_stars:magic-wand warning:warning--alt water_drop:rain-drop waving_hand:face--satisfied wb_sunny:sun wb_twilight:sunset weather_hail:hail weather_mix:mixed-rain-hail widgets:apps
width:arrows--horizontal wifi:wifi wifi_find:wifi/0 work_alert:portfolio workspaces:workspace
balance:scales earbuds_2:headphones shield:security thermostat:temperature undo:undo bolt_filled:flash--filled memory_alt:own/ram
""".split())

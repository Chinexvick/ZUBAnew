import type { PhotoSource } from '../components/Photo';

export type Item = { name: string; photo: PhotoSource; cutout?: boolean };

const px = (pexels: number, alt: string): PhotoSource => ({ pexels, alt });

/** Places across Africa, shown in the two scrolling rows on the home page (Pexels licence). */
export const itemRows: Item[][] = [
  [
    { name: 'Lagos', photo: px(37405043, 'Lagos lagoon with the green tower and a speedboat') },
    { name: 'Accra', photo: px(20131678, 'Independence Arch in Accra, Ghana') },
    { name: 'Nairobi', photo: px(29069329, 'Nairobi skyline at dusk') },
    { name: 'Zanzibar', photo: px(14408604, 'A beach with palm trees in Zanzibar') },
    { name: 'Giza', photo: px(15127202, 'The pyramids of Giza at sunset') },
    { name: 'Victoria Falls', photo: px(23232507, 'Victoria Falls pouring over the cliffs') },
    { name: 'Marrakech', photo: px(22711558, 'A covered market street in Marrakech') },
    { name: 'Cape Town', photo: px(8470660, 'Table Mountain above Cape Town') },
    { name: 'Kilimanjaro', photo: px(15994021, 'Mount Kilimanjaro under a blue sky') },
    { name: 'Lagos', photo: px(32656347, 'Lagos city by the ocean') },
  ],
  [
    { name: 'Maasai culture', photo: px(11568265, 'A Maasai woman in traditional beads, Kilimanjaro Region') },
    { name: 'Zambezi', photo: px(27878404, 'Aerial view of Victoria Falls on the Zambezi') },
    { name: 'Marrakech', photo: px(29038454, 'Sunlit alley in the Marrakech souk') },
    { name: 'Lagos', photo: px(36602313, 'Lagos skyline at sunset from the water') },
    { name: 'Black Star Square', photo: px(6374574, 'Black Star Square in Accra') },
    { name: 'Nairobi', photo: px(29069344, 'Nairobi skyscrapers in daylight') },
    { name: 'Batoka Gorge', photo: px(3378996, 'Victoria Falls Bridge over the Batoka Gorge') },
    { name: 'Cape Town', photo: px(38194011, 'Table Mountain above Cape Town at dawn') },
    { name: 'Accra beach', photo: px(30035716, 'Aerial view of a beach in Accra') },
    { name: 'Zanzibar', photo: px(5582144, 'Kiwengwa beach, Zanzibar') },
    { name: 'Uhuru Park', photo: px(9833514, 'Nairobi skyline from Uhuru Park') },
  ],
];

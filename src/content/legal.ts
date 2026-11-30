export type LegalDoc = {
  title: string;
  updated: string;
  intro: string;
  sections: { id: string; title: string; body: (string | string[])[] }[];
};

export const legal: Record<'privacy' | 'terms', LegalDoc> = {
  privacy: {
    title: 'Privacy Policy',
    updated: 'November 2026',
    intro:
      'This policy explains what Zualingo collects through this website and the waitlist, how we use it and the choices you have. We process personal data in line with the Nigeria Data Protection Act 2023 and other applicable laws.',
    sections: [
      {
        id: 'data-we-collect',
        title: 'Information we collect',
        body: [
          [
            'Your email address, when you join the waitlist.',
            'Which part of the site you joined from and the time you joined.',
            'Basic technical data our hosting provider records to keep the site running, such as IP address and browser type.',
          ],
        ],
      },
      {
        id: 'how-we-use',
        title: 'How we use your information',
        body: [
          [
            'To tell you when Zualingo opens and share important launch news.',
            'To keep the waitlist free of spam and abuse.',
            'To understand which parts of the site bring people to the waitlist.',
          ],
          'We do not sell your email or share it for advertising.',
        ],
      },
      {
        id: 'storage',
        title: 'Where your data is stored',
        body: ['Waitlist emails are stored in a managed Postgres database. Only the Zualingo team can access it.'],
      },
      {
        id: 'your-rights',
        title: 'Your rights',
        body: [
          'You can ask to see, correct or delete your data at any time. Reply to any email from us or reach us through the Contact page, and we will act on your request.',
        ],
      },
      {
        id: 'changes',
        title: 'Changes to this policy',
        body: ['If we change how we use your data, we will update this page and the date at the top.'],
      },
    ],
  },
  terms: {
    title: 'Terms of Service',
    updated: 'November 2026',
    intro:
      'These terms apply to your use of the Zualingo website and waitlist. Separate terms will apply to the Zualingo app when it launches.',
    sections: [
      {
        id: 'waitlist',
        title: 'The waitlist',
        body: [
          'Joining the waitlist is free. It does not guarantee access by a certain date, and your place in line is for information only.',
        ],
      },
      {
        id: 'use',
        title: 'Using this website',
        body: [
          [
            'Do not submit someone else’s email address without their permission.',
            'Do not try to disrupt the site or overload the waitlist with automated sign-ups.',
          ],
        ],
      },
      {
        id: 'content',
        title: 'Content',
        body: [
          'Text, app screens and the Zualingo name and logo belong to Zualingo. Place photos are from Pexels and used under the Pexels licence.',
        ],
      },
      {
        id: 'premium',
        title: 'Plans and prices',
        body: ['Prices shown on this site are for information and may change before launch. The price you pay is the one shown in the app when you subscribe.'],
      },
      {
        id: 'contact',
        title: 'Contact',
        body: ['Questions about these terms? Reach us through the Contact page.'],
      },
    ],
  },
};

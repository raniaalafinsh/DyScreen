// Decorative fictional classroom story: enter, collect paper, then write with pauses.
export default function ClassroomScene() {
  return (
    <svg
      className="classroom-film"
      viewBox="0 0 1440 900"
      preserveAspectRatio="xMidYMid slice"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id="room-wall" x2="1" y2="1">
          <stop stopColor="#202b58" />
          <stop offset="1" stopColor="#462b68" />
        </linearGradient>
        <linearGradient id="room-floor" x2="0" y2="1">
          <stop stopColor="#24294e" />
          <stop offset="1" stopColor="#121a34" />
        </linearGradient>
        <linearGradient id="window-light" x2="1" y2="1">
          <stop stopColor="#a6bcff" />
          <stop offset="1" stopColor="#7664d8" />
        </linearGradient>
        <linearGradient id="jumper" x2="1" y2="1">
          <stop stopColor="#9e9aef" />
          <stop offset="1" stopColor="#686cc2" />
        </linearGradient>
        <filter id="room-glow">
          <feGaussianBlur stdDeviation="30" />
        </filter>
      </defs>
      <rect width="1440" height="900" fill="url(#room-wall)" />
      <path d="M0 595 L1440 520 V900 H0Z" fill="url(#room-floor)" />
      <path
        d="M0 595 L1440 520 M0 720 L1440 615 M300 900 L670 560 M1000 900 L1010 545"
        stroke="#6c6b9b"
        opacity=".15"
      />
      <ellipse
        cx="1150"
        cy="280"
        rx="270"
        ry="200"
        fill="#9e58c3"
        opacity=".14"
        filter="url(#room-glow)"
      />
      <g className="classroom-window">
        <rect
          x="1040"
          y="115"
          width="270"
          height="260"
          rx="10"
          fill="#242746"
          stroke="#7473ae"
          strokeWidth="9"
        />
        <rect
          x="1053"
          y="128"
          width="244"
          height="233"
          rx="4"
          fill="url(#window-light)"
          opacity=".6"
        />
        <path
          d="M1175 125 V365 M1053 245 H1297"
          stroke="#474d81"
          strokeWidth="10"
        />
        <path
          d="M1050 375 L760 660 L1300 630 L1300 375Z"
          fill="#9fafff"
          opacity=".045"
        />
      </g>
      <g>
        <path
          d="M75 255 L245 241 V614 L75 624Z"
          fill="#111a35"
          stroke="#54567e"
          strokeWidth="8"
        />
        <path d="M89 267 L230 255 V602 L89 611Z" fill="#2b3458" />
        <circle cx="209" cy="447" r="5" fill="#c3a6dd" />
        <rect
          x="121"
          y="291"
          width="69"
          height="74"
          rx="3"
          fill="#9eb5dd"
          opacity=".2"
        />
      </g>
      <g>
        <rect
          x="365"
          y="155"
          width="465"
          height="263"
          rx="9"
          fill="#243e50"
          stroke="#696f91"
          strokeWidth="10"
        />
        <path
          d="M406 206 H653 M406 234 H733 M406 264 H582"
          stroke="#b7cfda"
          strokeWidth="3"
          opacity=".25"
          strokeLinecap="round"
        />
        <text
          x="792"
          y="335"
          textAnchor="end"
          fill="#d0d6eb"
          opacity=".4"
          fontSize="26"
          fontFamily="Georgia"
        >
          {"\u05db\u05ea\u05d1 \u05d9\u05d3"}
        </text>
        <text
          x="792"
          y="375"
          textAnchor="end"
          fill="#d0d6eb"
          opacity=".4"
          fontSize="27"
          fontFamily="Georgia"
        >
          {"\u062e\u0637 \u0627\u0644\u064a\u062f"}
        </text>
        <path d="M350 426 H845" stroke="#717596" strokeWidth="10" />
      </g>
      <g opacity=".65">
        <path d="M270 630 L535 610 L585 660 L315 685Z" fill="#62658f" />
        <path
          d="M315 685 V810 M560 661 V770"
          stroke="#343858"
          strokeWidth="13"
        />
        <path d="M1230 590 L1420 578 L1475 623 L1275 640Z" fill="#62658f" />
        <path d="M1280 640 V745" stroke="#343858" strokeWidth="13" />
      </g>
      <ellipse
        cx="995"
        cy="775"
        rx="210"
        ry="34"
        fill="#0b1129"
        opacity=".45"
      />
      <g className="classroom-character">
        <g className="character-bob">
          <path
            d="M938 540 L927 693 L905 739 M980 542 L992 689 L1018 733"
            stroke="#2b315b"
            strokeWidth="25"
            fill="none"
            strokeLinecap="round"
          />
          <path
            d="M881 741 H923 M1004 738 H1044"
            stroke="#a3a7cc"
            strokeWidth="16"
            strokeLinecap="round"
          />
          <path
            d="M913 425 Q955 396 999 427 L1015 550 Q961 570 907 549Z"
            fill="url(#jumper)"
          />
          <rect x="947" y="381" width="27" height="37" rx="12" fill="#c6a8bd" />
          <ellipse cx="960" cy="359" rx="46" ry="52" fill="#d7bac8" />
          <path
            d="M913 357 Q902 298 955 298 Q1015 290 1008 359 L991 339 Q959 348 936 328 L919 367Z"
            fill="#24243e"
          />
          <path
            d="M977 363 H980 M940 363 H943"
            stroke="#34314f"
            strokeWidth="4"
            strokeLinecap="round"
          />
          <path
            d="M953 385 Q963 388 971 383"
            stroke="#a07e9a"
            strokeWidth="2"
            fill="none"
          />
          <path
            className="paper-reaching-arm"
            d="M921 437 Q878 482 864 513"
            stroke="#9994e6"
            strokeWidth="24"
            fill="none"
            strokeLinecap="round"
          />
          <g className="character-writing-arm">
            <path
              d="M996 438 Q1053 471 1093 526"
              stroke="#8785d9"
              strokeWidth="25"
              fill="none"
              strokeLinecap="round"
            />
            <ellipse cx="1096" cy="530" rx="13" ry="11" fill="#d7bac8" />
            <g className="classroom-pencil">
              <path
                d="M1100 533 L1126 480"
                stroke="#d5b6ed"
                strokeWidth="6"
                strokeLinecap="round"
              />
              <path d="M1100 533 L1097 541" stroke="#edddc8" strokeWidth="4" />
            </g>
          </g>
        </g>
      </g>
      <g className="main-desk">
        <path d="M785 568 L1120 537 L1220 604 L876 646Z" fill="#7775a5" />
        <path
          d="M876 646 L1220 604 V622 L876 666 L785 589 V568Z"
          fill="#4b4d79"
        />
        <path
          d="M817 609 V797 M899 661 V845 M1189 625 V778"
          stroke="#333858"
          strokeWidth="15"
          strokeLinecap="round"
        />
      </g>
      <g className="classroom-paper">
        <path d="M914 575 L1061 558 L1146 607 L997 626Z" fill="#e7e9f8" />
        <g
          className="classroom-ink"
          fill="none"
          stroke="#626da3"
          strokeWidth="2"
          strokeLinecap="round"
        >
          <path
            pathLength="100"
            d="M1062 577 l-12 5 -4 -3 -8 5 -9 -2 -5 5 -13 -2 -5 5 -11 -2"
          />
          <path
            pathLength="100"
            d="M1080 589 l-9 3 -8 -2 -4 6 -12 -2 -6 5 -11 -3 -9 6"
          />
          <path pathLength="100" d="M1096 601 l-8 5 -6 -3 -7 5 -9 -1 -4 4" />
        </g>
      </g>
    </svg>
  );
}
